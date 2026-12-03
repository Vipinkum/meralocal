<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    private const PHONE_RULE = ['required', 'regex:/^[6-9]\d{9}$/'];

    public function __construct(private OtpService $otp)
    {
    }

    public function requestOtp(Request $request): JsonResponse
    {
        $data = $request->validate(['phone' => self::PHONE_RULE]);

        $this->otp->issue($data['phone']);

        return response()->json(['message' => 'OTP sent.']);
    }

    public function verifyOtp(Request $request): JsonResponse
    {
        $data = $request->validate([
            'phone' => self::PHONE_RULE,
            'code' => ['required', 'digits:6'],
            'role' => ['nullable', 'in:customer,worker'],
            'name' => ['nullable', 'string', 'max:80'],
        ]);

        if (! $this->otp->verify($data['phone'], $data['code'])) {
            throw ValidationException::withMessages(['code' => ['Wrong or expired OTP. Please send the OTP again.']]);
        }

        $user = User::where('phone', $data['phone'])->first();

        if (! $user) {
            // "role" is only honoured when the account is first created; admins are never created here.
            $user = User::create([
                'name' => $data['name'] ?? 'Mera Local User',
                'phone' => $data['phone'],
                'role' => $data['role'] ?? 'customer',
                'language' => 'hi',
                'is_active' => true,
            ]);

            if ($user->isWorker()) {
                $user->workerProfile()->create([]);
            }
        }

        abort_unless($user->is_active, 403, 'This account is disabled.');

        $user->load('workerProfile.categories');

        return response()->json([
            'token' => $user->createToken('mobile')->plainTextToken,
            'user' => new UserResource($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $token = $request->user()->currentAccessToken();
        if ($token && method_exists($token, 'delete')) {
            $token->delete();
        }

        return response()->json(['message' => 'Logged out.']);
    }

    public function me(Request $request): UserResource
    {
        return new UserResource($request->user()->load('workerProfile.categories'));
    }

    public function updateMe(Request $request): UserResource
    {
        $data = $request->validate([
            'name' => ['sometimes', 'string', 'max:80'],
            'language' => ['sometimes', 'in:'.implode(',', config('meralocal.languages'))],
            'village_id' => ['sometimes', 'nullable', 'exists:villages,id'],
        ]);

        $request->user()->update($data);

        return new UserResource($request->user()->fresh()->load('workerProfile.categories'));
    }
}
