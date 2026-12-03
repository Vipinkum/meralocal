<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Category;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Support\Facades\DB;

class BookingService
{
    /**
     * Create a booking.
     * - individual: a request to one verified worker (exactly one item, quantity 1).
     * - team: an open request ("2 masons + 5 helpers"); matching workers can accept a slot each.
     */
    public function create(User $customer, array $data): Booking
    {
        return DB::transaction(function () use ($customer, $data) {
            $type = $data['type'];
            $days = (int) ($data['days'] ?? 1);
            $target = null;
            $profile = null;

            if ($type === 'individual') {
                abort_if(count($data['items']) !== 1, 422, 'An individual booking needs exactly one service.');

                $target = User::query()
                    ->where('role', 'worker')
                    ->where('is_active', true)
                    ->find($data['worker_id'] ?? null);
                abort_if(! $target, 422, 'Worker not found.');

                $profile = $target->workerProfile()->with('categories')->first();
                abort_if(
                    ! $profile || ! $profile->isVerified() || ! $profile->is_available,
                    422,
                    'This worker is not available right now.'
                );
            }

            $items = [];
            $perDay = 0;

            foreach ($data['items'] as $row) {
                $category = Category::query()->where('is_active', true)->findOrFail($row['category_id']);
                $quantity = $type === 'individual' ? 1 : (int) $row['quantity'];

                if ($profile) {
                    abort_unless(
                        $profile->categories->contains('id', $category->id),
                        422,
                        'This worker does not offer that service.'
                    );
                    $rate = $profile->rateFor($category);
                } else {
                    $rate = (int) $category->default_daily_rate;
                }

                $items[] = [
                    'category_id' => $category->id,
                    'quantity' => $quantity,
                    'daily_rate' => $rate,
                ];
                $perDay += $quantity * $rate;
            }

            $booking = Booking::create([
                'customer_id' => $customer->id,
                'target_worker_id' => $target?->id,
                'type' => $type,
                'village_id' => $data['village_id'] ?? $customer->village_id,
                'address_text' => $data['address_text'] ?? null,
                'description' => $data['description'] ?? null,
                'start_date' => $data['start_date'],
                'start_time' => $data['start_time'] ?? '08:00',
                'days' => $days,
                'status' => Booking::PENDING,
                'estimated_amount' => $perDay * $days,
            ]);

            $booking->items()->createMany($items);
            $this->log($booking, null, Booking::PENDING, $customer, 'Booking created');

            return $booking;
        });
    }

    /** A worker takes one open slot. When every slot is filled the booking becomes confirmed. */
    public function accept(Booking $booking, User $worker): Booking
    {
        return DB::transaction(function () use ($booking, $worker) {
            $booking = Booking::query()->whereKey($booking->id)->lockForUpdate()->firstOrFail();

            abort_unless($booking->status === Booking::PENDING, 422, 'This request is no longer open.');

            $profile = $worker->workerProfile()->with('categories')->first();
            abort_if(! $profile, 403, 'Worker profile missing.');
            abort_unless($profile->isVerified(), 403, 'Your profile is waiting for admin approval.');

            abort_if(
                $booking->target_worker_id && (int) $booking->target_worker_id !== $worker->id,
                403,
                'This request is for another worker.'
            );

            abort_if(
                $booking->assignments()->where('worker_id', $worker->id)->exists()
                    || $booking->declines()->where('worker_id', $worker->id)->exists(),
                422,
                'You have already responded to this request.'
            );

            $booking->load('items');
            $open = $this->openSlots($booking);

            $categoryId = null;
            foreach ($profile->categories as $category) {
                if (($open[$category->id] ?? 0) > 0) {
                    $categoryId = $category->id;
                    break;
                }
            }
            abort_if($categoryId === null, 422, 'No open slot for your skills.');

            $item = $booking->items->firstWhere('category_id', $categoryId);

            $booking->assignments()->create([
                'worker_id' => $worker->id,
                'category_id' => $categoryId,
                'daily_rate' => $item->daily_rate,
            ]);
            $open[$categoryId]--;

            if (array_sum($open) === 0) {
                $this->setStatus($booking, Booking::CONFIRMED, $worker, 'All workers assigned');
            }

            return $booking->refresh();
        });
    }

    public function decline(Booking $booking, User $worker): Booking
    {
        return DB::transaction(function () use ($booking, $worker) {
            $booking = Booking::query()->whereKey($booking->id)->lockForUpdate()->firstOrFail();

            abort_unless($booking->status === Booking::PENDING, 422, 'This request is no longer open.');
            abort_if(
                $booking->target_worker_id && (int) $booking->target_worker_id !== $worker->id,
                403,
                'This request is for another worker.'
            );

            $booking->declines()->firstOrCreate(['worker_id' => $worker->id]);

            if ((int) $booking->target_worker_id === $worker->id) {
                $this->setStatus($booking, Booking::REJECTED, $worker, 'Declined by worker');
            }

            return $booking->refresh();
        });
    }

    public function start(Booking $booking, User $worker): Booking
    {
        abort_unless($booking->hasWorker($worker), 403, 'You are not assigned to this booking.');
        abort_unless($booking->status === Booking::CONFIRMED, 422, 'Only a confirmed booking can be started.');

        $this->setStatus($booking, Booking::IN_PROGRESS, $worker, 'Work started');

        return $booking->refresh();
    }

    /** Completing creates one pending payment per assigned worker (rate x days). */
    public function complete(Booking $booking, User $worker): Booking
    {
        abort_unless($booking->hasWorker($worker), 403, 'You are not assigned to this booking.');
        abort_unless($booking->status === Booking::IN_PROGRESS, 422, 'Only work in progress can be completed.');

        return DB::transaction(function () use ($booking, $worker) {
            $this->setStatus($booking, Booking::COMPLETED, $worker, 'Work completed');
            $booking->update(['completed_at' => now()]);

            foreach ($booking->assignments as $assignment) {
                Payment::firstOrCreate(
                    ['booking_id' => $booking->id, 'worker_id' => $assignment->worker_id],
                    ['amount' => $assignment->daily_rate * $booking->days, 'status' => 'pending']
                );
            }

            return $booking->refresh();
        });
    }

    public function cancel(Booking $booking, User $customer, ?string $reason = null): Booking
    {
        abort_unless((int) $booking->customer_id === $customer->id, 403, 'Not your booking.');
        abort_unless(
            in_array($booking->status, [Booking::PENDING, Booking::CONFIRMED], true),
            422,
            'This booking can no longer be cancelled.'
        );

        $booking->update(['cancelled_reason' => $reason]);
        $this->setStatus($booking, Booking::CANCELLED, $customer, $reason);

        return $booking->refresh();
    }

    public function markPaid(Booking $booking, User $worker, string $method): Payment
    {
        abort_unless($booking->hasWorker($worker), 403, 'You are not assigned to this booking.');
        abort_unless($booking->status === Booking::COMPLETED, 422, 'Payment can be recorded after completion.');

        $payment = $booking->payments()->where('worker_id', $worker->id)->firstOrFail();
        abort_if($payment->status === 'paid', 422, 'Already marked as paid.');

        $payment->update(['status' => 'paid', 'method' => $method, 'paid_at' => now()]);

        return $payment;
    }

    /** category_id => number of open slots still to be filled. */
    public function openSlots(Booking $booking): array
    {
        $needed = [];
        foreach ($booking->items as $item) {
            $needed[$item->category_id] = ($needed[$item->category_id] ?? 0) + $item->quantity;
        }

        $assigned = $booking->assignments()->get()->groupBy('category_id');

        $open = [];
        foreach ($needed as $categoryId => $count) {
            $open[$categoryId] = max(0, $count - ($assigned[$categoryId] ?? collect())->count());
        }

        return $open;
    }

    private function setStatus(Booking $booking, string $to, ?User $by, ?string $remarks = null): void
    {
        $from = $booking->status;
        $booking->update(['status' => $to]);
        $this->log($booking, $from, $to, $by, $remarks);
    }

    private function log(Booking $booking, ?string $from, string $to, ?User $by, ?string $remarks = null): void
    {
        $booking->histories()->create([
            'from_status' => $from,
            'to_status' => $to,
            'changed_by' => $by?->id,
            'remarks' => $remarks,
        ]);
    }
}
