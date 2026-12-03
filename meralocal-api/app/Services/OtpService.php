<?php

namespace App\Services;

use App\Models\OtpCode;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Log;
use RuntimeException;

class OtpService
{
    public function issue(string $phone): void
    {
        $code = $this->mode() === 'testing'
            ? (string) config('meralocal.otp.testing_code')
            : (string) random_int(100000, 999999);

        OtpCode::where('phone', $phone)->delete();

        OtpCode::create([
            'phone' => $phone,
            'code_hash' => Hash::make($code),
            'expires_at' => now()->addMinutes((int) config('meralocal.otp.ttl_minutes')),
        ]);

        $this->deliver($phone, $code);
    }

    public function verify(string $phone, string $code): bool
    {
        $otp = OtpCode::where('phone', $phone)->latest('id')->first();

        if (! $otp || $otp->expires_at->isPast()) {
            return false;
        }

        if ($otp->attempts >= (int) config('meralocal.otp.max_attempts')) {
            return false;
        }

        $otp->increment('attempts');

        if (! Hash::check($code, $otp->code_hash)) {
            return false;
        }

        $otp->delete();

        return true;
    }

    /** Plug your SMS provider in here (MSG91, Twilio, Fast2SMS ...). Never log the code itself. */
    protected function deliver(string $phone, string $code): void
    {
        if ($this->mode() === 'sms') {
            Log::warning('OTP generated but no SMS provider is configured in OtpService::deliver().', [
                'phone_last4' => substr($phone, -4),
            ]);
        }
    }

    private function mode(): string
    {
        $mode = config('meralocal.otp.mode');

        if ($mode === 'testing' && app()->environment('production')) {
            throw new RuntimeException('OTP_MODE=testing is not allowed in production. Set OTP_MODE=sms.');
        }

        return $mode;
    }
}
