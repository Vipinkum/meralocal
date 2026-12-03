<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $viewer = $request->user();
        $assignedToViewer = $viewer
            && $this->relationLoaded('workers')
            && $this->workers->contains('id', $viewer->id);
        $isCustomer = $viewer && (int) $this->customer_id === $viewer->id;

        return [
            'id' => $this->id,
            'type' => $this->type,
            'status' => $this->status,
            'start_date' => $this->start_date?->toDateString(),
            'start_time' => $this->start_time,
            'days' => $this->days,
            'estimated_amount' => $this->estimated_amount,
            'address_text' => $this->address_text,
            'description' => $this->description,
            'cancelled_reason' => $this->cancelled_reason,
            'target_worker_id' => $this->target_worker_id,
            'village' => $this->whenLoaded('village', fn () => $this->village ? [
                'id' => $this->village->id,
                'name_en' => $this->village->name_en,
                'name_hi' => $this->village->name_hi,
            ] : null),
            'customer' => $this->whenLoaded('customer', fn () => [
                'id' => $this->customer->id,
                'name' => $this->customer->name,
                // Phone is shared only with a worker who has accepted the job.
                'phone' => $assignedToViewer ? $this->customer->phone : null,
            ]),
            'items' => $this->whenLoaded('items', fn () => $this->items->map(fn ($i) => [
                'category_id' => $i->category_id,
                'name_en' => $i->category?->name_en,
                'name_hi' => $i->category?->name_hi,
                'quantity' => $i->quantity,
                'daily_rate' => $i->daily_rate,
            ])->values()),
            'workers' => $this->whenLoaded('workers', fn () => $this->workers->map(fn ($w) => [
                'id' => $w->id,
                'name' => $w->name,
                // Phone is shared with the customer once the booking is confirmed.
                'phone' => $isCustomer && $this->status !== 'pending' ? $w->phone : null,
                'daily_rate' => $w->pivot->daily_rate,
            ])->values()),
            'history' => $this->whenLoaded('histories', fn () => $this->histories->map(fn ($h) => [
                'from' => $h->from_status,
                'to' => $h->to_status,
                'remarks' => $h->remarks,
                'at' => $h->created_at?->toIso8601String(),
            ])->values()),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
