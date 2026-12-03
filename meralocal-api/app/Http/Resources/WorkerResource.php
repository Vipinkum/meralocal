<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** Public view of a worker profile. The phone number is never exposed here. */
class WorkerResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->user_id,
            'name' => $this->user?->name,
            'village' => $this->village ? [
                'id' => $this->village->id,
                'name_en' => $this->village->name_en,
                'name_hi' => $this->village->name_hi,
            ] : null,
            'experience_years' => $this->experience_years,
            'daily_rate' => $this->daily_rate,
            'bio' => $this->bio,
            'is_available' => $this->is_available,
            'rating_avg' => $this->rating_avg,
            'rating_count' => $this->rating_count,
            'categories' => $this->categories->map(fn ($c) => [
                'id' => $c->id,
                'slug' => $c->slug,
                'name_en' => $c->name_en,
                'name_hi' => $c->name_hi,
                'daily_rate' => $c->pivot->daily_rate ?: $this->daily_rate ?: $c->default_daily_rate,
            ])->values(),
        ];
    }
}
