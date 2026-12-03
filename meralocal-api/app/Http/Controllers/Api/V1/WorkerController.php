<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Http\Resources\UserResource;
use App\Http\Resources\WorkerResource;
use App\Models\Booking;
use App\Models\Payment;
use App\Models\WorkerProfile;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class WorkerController extends Controller
{
    /** Customer-side search over verified workers. */
    public function index(Request $request): AnonymousResourceCollection
    {
        $filters = $request->validate([
            'category_id' => ['nullable', 'integer'],
            'village_id' => ['nullable', 'integer'],
            'available' => ['nullable', 'boolean'],
            'q' => ['nullable', 'string', 'max:60'],
        ]);

        $query = WorkerProfile::query()
            ->with(['user', 'village', 'categories'])
            ->where('verification_status', 'verified')
            ->whereHas('user', fn ($u) => $u->where('is_active', true));

        if (! empty($filters['category_id'])) {
            $query->whereHas('categories', fn ($c) => $c->where('categories.id', $filters['category_id']));
        }
        if (! empty($filters['village_id'])) {
            $query->where('village_id', $filters['village_id']);
        }
        if ($request->boolean('available')) {
            $query->where('is_available', true);
        }
        if (! empty($filters['q'])) {
            $query->whereHas('user', fn ($u) => $u->where('name', 'like', '%'.$filters['q'].'%'));
        }

        return WorkerResource::collection(
            $query->orderByDesc('is_available')->orderByDesc('rating_avg')->paginate(20)
        );
    }

    public function show(int $userId): WorkerResource
    {
        $profile = WorkerProfile::query()
            ->with(['user', 'village', 'categories'])
            ->where('user_id', $userId)
            ->where('verification_status', 'verified')
            ->firstOrFail();

        return new WorkerResource($profile);
    }

    public function profile(Request $request): UserResource
    {
        $this->ensureWorker($request);

        return new UserResource($request->user()->load('workerProfile.categories'));
    }

    public function updateProfile(Request $request): UserResource
    {
        $this->ensureWorker($request);

        $data = $request->validate([
            'village_id' => ['nullable', 'exists:villages,id'],
            'experience_years' => ['nullable', 'integer', 'between:0,60'],
            'daily_rate' => ['nullable', 'integer', 'between:100,5000'],
            'bio' => ['nullable', 'string', 'max:500'],
            'category_ids' => ['nullable', 'array'],
            'category_ids.*' => ['integer', 'exists:categories,id'],
        ]);

        $profile = $request->user()->workerProfile()->firstOrCreate([]);
        $profile->update(collect($data)->except('category_ids')->all());

        if (array_key_exists('category_ids', $data)) {
            $profile->categories()->sync($data['category_ids'] ?? []);
        }

        return new UserResource($request->user()->fresh()->load('workerProfile.categories'));
    }

    public function setAvailability(Request $request): JsonResponse
    {
        $this->ensureWorker($request);

        $data = $request->validate(['is_available' => ['required', 'boolean']]);

        $request->user()->workerProfile()->firstOrCreate([])->update([
            'is_available' => $data['is_available'],
        ]);

        return response()->json(['is_available' => (bool) $data['is_available']]);
    }

    /** New job requests this worker can still accept or decline. */
    public function jobs(Request $request): AnonymousResourceCollection
    {
        $this->ensureWorker($request);

        $user = $request->user();
        $categoryIds = $user->workerProfile?->categories()->pluck('categories.id')->all() ?? [];

        $query = Booking::query()
            ->where('status', Booking::PENDING)
            ->whereDoesntHave('declines', fn ($q) => $q->where('worker_id', $user->id))
            ->whereDoesntHave('assignments', fn ($q) => $q->where('worker_id', $user->id))
            ->where(function ($q) use ($user, $categoryIds) {
                $q->where('target_worker_id', $user->id)
                    ->orWhere(function ($q) use ($categoryIds) {
                        $q->whereNull('target_worker_id')
                            ->whereHas('items', fn ($i) => $i->whereIn('category_id', $categoryIds));
                    });
            })
            ->with(BookingController::RELATIONS)
            ->latest();

        return BookingResource::collection($query->paginate(20));
    }

    public function earnings(Request $request): JsonResponse
    {
        $this->ensureWorker($request);

        $user = $request->user();
        $payments = Payment::query()->where('worker_id', $user->id);

        $history = (clone $payments)
            ->with('booking.items.category')
            ->latest()
            ->limit(20)
            ->get()
            ->map(function (Payment $p) {
                $category = $p->booking?->items->first()?->category;

                return [
                    'booking_id' => $p->booking_id,
                    'title_en' => $category?->name_en,
                    'title_hi' => $category?->name_hi,
                    'amount' => $p->amount,
                    'method' => $p->method,
                    'status' => $p->status,
                    'paid_at' => $p->paid_at?->toIso8601String(),
                ];
            });

        return response()->json([
            'month_earnings' => (int) (clone $payments)
                ->where('status', 'paid')
                ->where('paid_at', '>=', now()->startOfMonth())
                ->sum('amount'),
            'pending_amount' => (int) (clone $payments)->where('status', 'pending')->sum('amount'),
            'completed_jobs' => Booking::query()
                ->where('status', Booking::COMPLETED)
                ->whereHas('assignments', fn ($q) => $q->where('worker_id', $user->id))
                ->count(),
            'rating_avg' => $user->workerProfile?->rating_avg ?? 0,
            'history' => $history,
        ]);
    }

    private function ensureWorker(Request $request): void
    {
        abort_unless($request->user()->isWorker(), 403, 'Only workers can do this.');
    }
}
