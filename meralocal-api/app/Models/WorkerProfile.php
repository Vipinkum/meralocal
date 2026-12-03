<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class WorkerProfile extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'is_available' => 'boolean',
            'rating_avg' => 'float',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function village(): BelongsTo
    {
        return $this->belongsTo(Village::class);
    }

    public function categories(): BelongsToMany
    {
        return $this->belongsToMany(Category::class, 'category_worker_profile')
            ->withPivot('daily_rate');
    }

    public function isVerified(): bool
    {
        return $this->verification_status === 'verified';
    }

    /** Rate for one category: the worker's own rate for it, else the profile rate, else the category default. */
    public function rateFor(Category $category): int
    {
        $pivotRate = $this->categories->firstWhere('id', $category->id)?->pivot?->daily_rate;

        return (int) ($pivotRate ?: ($this->daily_rate ?: $category->default_daily_rate));
    }
}
