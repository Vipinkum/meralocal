<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Booking extends Model
{
    public const PENDING = 'pending';
    public const CONFIRMED = 'confirmed';
    public const IN_PROGRESS = 'in_progress';
    public const COMPLETED = 'completed';
    public const CANCELLED = 'cancelled';
    public const REJECTED = 'rejected';
    public const DISPUTED = 'disputed';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'start_date' => 'date',
            'completed_at' => 'datetime',
        ];
    }

    public function customer(): BelongsTo
    {
        return $this->belongsTo(User::class, 'customer_id');
    }

    public function targetWorker(): BelongsTo
    {
        return $this->belongsTo(User::class, 'target_worker_id');
    }

    public function village(): BelongsTo
    {
        return $this->belongsTo(Village::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(BookingItem::class);
    }

    public function assignments(): HasMany
    {
        return $this->hasMany(BookingWorker::class);
    }

    public function workers(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'booking_workers', 'booking_id', 'worker_id')
            ->withPivot('category_id', 'daily_rate');
    }

    public function declines(): HasMany
    {
        return $this->hasMany(BookingDecline::class);
    }

    public function histories(): HasMany
    {
        return $this->hasMany(BookingStatusHistory::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function reviews(): HasMany
    {
        return $this->hasMany(Review::class);
    }

    public function hasWorker(User $user): bool
    {
        return $this->assignments()->where('worker_id', $user->id)->exists();
    }
}
