<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class UserResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'phone' => $this->phone,
            'role' => $this->role,
            'language' => $this->language,
            'village_id' => $this->village_id,
            'worker_profile' => $this->when(
                $this->role === 'worker' && $this->relationLoaded('workerProfile') && $this->workerProfile,
                fn () => [
                    'village_id' => $this->workerProfile->village_id,
                    'experience_years' => $this->workerProfile->experience_years,
                    'daily_rate' => $this->workerProfile->daily_rate,
                    'bio' => $this->workerProfile->bio,
                    'is_available' => $this->workerProfile->is_available,
                    'verification_status' => $this->workerProfile->verification_status,
                    'rating_avg' => $this->workerProfile->rating_avg,
                    'rating_count' => $this->workerProfile->rating_count,
                    'category_ids' => $this->workerProfile->relationLoaded('categories')
                        ? $this->workerProfile->categories->pluck('id')->values()
                        : [],
                ]
            ),
        ];
    }
}
