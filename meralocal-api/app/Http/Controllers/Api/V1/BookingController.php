<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Review;
use App\Models\User;
use App\Models\WorkerProfile;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;

class BookingController extends Controller
{
    public const RELATIONS = ['village', 'customer', 'items.category', 'workers', 'histories'];

    public function __construct(private BookingService $bookings)
    {
    }

    public function store(Request $request): JsonResponse
    {
        abort_unless($request->user()->isCustomer(), 403, 'Only customers can create bookings.');

        $data = $request->validate([
            'type' => ['required', 'in:individual,team'],
            'worker_id' => ['required_if:type,individual', 'nullable', 'integer'],
            'items' => ['required', 'array', 'min:1', 'max:6'],
            'items.*.category_id' => ['required', 'integer', 'exists:categories,id'],
            'items.*.quantity' => ['required_if:type,team', 'nullable', 'integer', 'min:1', 'max:50'],
            'village_id' => ['nullable', 'exists:villages,id'],
            'address_text' => ['nullable', 'string', 'max:255'],
            'description' => ['nullable', 'string', 'max:1000'],
            'start_date' => ['required', 'date', 'after_or_equal:today'],
            'start_time' => ['nullable', 'date_format:H:i'],
            'days' => ['nullable', 'integer', 'min:1', 'max:60'],
        ]);

        $booking = $this->bookings->create($request->user(), $data);

        return (new BookingResource($booking->load(self::RELATIONS)))
            ->response()
            ->setStatusCode(201);
    }

    public function index(Request $request): AnonymousResourceCollection
    {
        $user = $request->user();

        $query = Booking::query()->with(self::RELATIONS)->latest();

        if ($user->isWorker()) {
            $query->whereHas('assignments', fn ($a) => $a->where('worker_id', $user->id));
        } else {
            $query->where('customer_id', $user->id);
        }

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        }

        return BookingResource::collection($query->paginate(20));
    }

    public function show(Request $request, Booking $booking): BookingResource
    {
        $user = $request->user();

        $allowed = $user->isAdmin()
            || (int) $booking->customer_id === $user->id
            || $booking->hasWorker($user)
            || ($user->isWorker()
                && $booking->status === Booking::PENDING
                && (! $booking->target_worker_id || (int) $booking->target_worker_id === $user->id));

        abort_unless($allowed, 403, 'You cannot view this booking.');

        return new BookingResource($booking->load(self::RELATIONS));
    }

    public function accept(Request $request, Booking $booking): BookingResource
    {
        $this->ensureWorker($request);

        return $this->respond($this->bookings->accept($booking, $request->user()));
    }

    public function decline(Request $request, Booking $booking): BookingResource
    {
        $this->ensureWorker($request);

        return $this->respond($this->bookings->decline($booking, $request->user()));
    }

    public function start(Request $request, Booking $booking): BookingResource
    {
        $this->ensureWorker($request);

        return $this->respond($this->bookings->start($booking, $request->user()));
    }

    public function complete(Request $request, Booking $booking): BookingResource
    {
        $this->ensureWorker($request);

        return $this->respond($this->bookings->complete($booking, $request->user()));
    }

    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:255']]);

        return $this->respond($this->bookings->cancel($booking, $request->user(), $data['reason'] ?? null));
    }

    public function markPaid(Request $request, Booking $booking): JsonResponse
    {
        $this->ensureWorker($request);

        $data = $request->validate(['method' => ['required', 'in:cash,upi']]);
        $payment = $this->bookings->markPaid($booking, $request->user(), $data['method']);

        return response()->json([
            'booking_id' => $booking->id,
            'amount' => $payment->amount,
            'method' => $payment->method,
            'status' => $payment->status,
        ]);
    }

    public function review(Request $request, Booking $booking): JsonResponse
    {
        $user = $request->user();
        abort_unless((int) $booking->customer_id === $user->id, 403, 'Not your booking.');
        abort_unless($booking->status === Booking::COMPLETED, 422, 'You can review after the work is completed.');

        $data = $request->validate([
            'worker_id' => ['required', 'integer'],
            'rating' => ['required', 'integer', 'between:1,5'],
            'comment' => ['nullable', 'string', 'max:500'],
        ]);

        abort_unless(
            $booking->assignments()->where('worker_id', $data['worker_id'])->exists(),
            422,
            'That worker did not work on this booking.'
        );
        abort_if(
            Review::where('booking_id', $booking->id)->where('worker_id', $data['worker_id'])->exists(),
            422,
            'You have already reviewed this worker for this booking.'
        );

        DB::transaction(function () use ($booking, $user, $data) {
            Review::create([
                'booking_id' => $booking->id,
                'customer_id' => $user->id,
                'worker_id' => $data['worker_id'],
                'rating' => $data['rating'],
                'comment' => $data['comment'] ?? null,
            ]);

            $reviews = Review::where('worker_id', $data['worker_id']);
            WorkerProfile::where('user_id', $data['worker_id'])->update([
                'rating_avg' => round((float) $reviews->avg('rating'), 2),
                'rating_count' => $reviews->count(),
            ]);
        });

        return response()->json(['message' => 'Thank you for your review.'], 201);
    }

    private function respond(Booking $booking): BookingResource
    {
        return new BookingResource($booking->load(self::RELATIONS));
    }

    private function ensureWorker(Request $request): void
    {
        abort_unless($request->user()->isWorker(), 403, 'Only workers can do this.');
    }
}
