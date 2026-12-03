<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\User;
use App\Models\Village;
use App\Models\WorkerProfile;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    public function run(): void
    {
        $this->categories();
        $this->villages();
        $this->admin();

        if (app()->environment(['local', 'staging'])) {
            $this->demoWorkers();
        }
    }

    private function categories(): void
    {
        $rows = [
            ['electrician', 'Electrician', 'इलेक्ट्रीशियन', 'zap', 500],
            ['plumber', 'Plumber', 'प्लंबर', 'droplet', 450],
            ['mason', 'Mason', 'मिस्त्री', 'layout-grid', 800],
            ['painter', 'Painter', 'पेंटर', 'paint-roller', 600],
            ['carpenter', 'Carpenter', 'बढ़ई', 'hammer', 650],
            ['helper', 'Helper', 'मज़दूर', 'users', 500],
        ];

        foreach ($rows as $i => [$slug, $en, $hi, $icon, $rate]) {
            Category::updateOrCreate(['slug' => $slug], [
                'name_en' => $en,
                'name_hi' => $hi,
                'icon' => $icon,
                'default_daily_rate' => $rate,
                'sort_order' => $i,
            ]);
        }
    }

    private function villages(): void
    {
        // Starter data only. Add your real launch villages from the admin panel.
        Village::updateOrCreate(['name_en' => 'Khurja'], ['name_hi' => 'खुर्जा']);
    }

    private function admin(): void
    {
        User::updateOrCreate(['email' => env('ADMIN_EMAIL', 'admin@meralocal.test')], [
            'name' => 'Admin',
            'role' => 'admin',
            // Set ADMIN_PASSWORD in .env before seeding anything that is not a local machine.
            'password' => env('ADMIN_PASSWORD', 'change-me-now'),
        ]);
    }

    private function demoWorkers(): void
    {
        $khurja = Village::where('name_en', 'Khurja')->first();

        $demo = [
            ['Ramesh Kumar', '9000000001', 'electrician', 8, 500],
            ['Sunil Verma', '9000000002', 'mason', 12, 800],
        ];

        foreach ($demo as [$name, $phone, $slug, $years, $rate]) {
            $user = User::updateOrCreate(['phone' => $phone], ['name' => $name, 'role' => 'worker']);
            $profile = WorkerProfile::updateOrCreate(['user_id' => $user->id], [
                'village_id' => $khurja?->id,
                'experience_years' => $years,
                'daily_rate' => $rate,
                'verification_status' => 'verified',
                'is_available' => true,
            ]);
            $profile->categories()->syncWithoutDetaching([Category::where('slug', $slug)->value('id')]);
        }
    }
}
