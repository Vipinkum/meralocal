<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Category;
use App\Models\Village;
use Illuminate\Http\JsonResponse;

class CatalogController extends Controller
{
    public function categories(): JsonResponse
    {
        $data = Category::query()
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->get(['id', 'slug', 'name_en', 'name_hi', 'icon', 'default_daily_rate']);

        return response()->json(['data' => $data]);
    }

    public function villages(): JsonResponse
    {
        $data = Village::query()
            ->where('is_active', true)
            ->orderBy('name_en')
            ->get(['id', 'name_en', 'name_hi', 'district', 'state', 'latitude', 'longitude']);

        return response()->json(['data' => $data]);
    }
}
