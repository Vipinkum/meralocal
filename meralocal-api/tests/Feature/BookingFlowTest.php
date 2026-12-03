<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\User;
use App\Models\Village;
use App\Models\WorkerProfile;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BookingFlowTest extends TestCase
{
    use RefreshDatabase;

    private Village $village;
    private Category $electrician;
    private Category $mason;
    private Category $helper;

    protected function setUp(): void
    {
        parent::setUp();

        config(['meralocal.otp.mode' => 'testing', 'meralocal.otp.testing_code' => '123456']);

        $this->village = Village::create(['name_en' => 'Khurja', 'name_hi' => 'खुर्जा']);
        $this->electrician = Category::create(['slug' => 'electrician', 'name_en' => 'Electrician', 'name_hi' => 'इलेक्ट्रीशियन', 'default_daily_rate' => 500]);
        $this->mason = Category::create(['slug' => 'mason', 'name_en' => 'Mason', 'name_hi' => 'मिस्त्री', 'default_daily_rate' => 800]);
        $this->helper = Category::create(['slug' => 'helper', 'name_en' => 'Helper', 'name_hi' => 'मज़दूर', 'default_daily_rate' => 500]);
    }

    private function customer(string $phone = '9111111111'): User
    {
        return User::create(['name' => 'Anita', 'phone' => $phone, 'role' => 'customer']);
    }

    private function worker(string $phone, Category $category, string $status = 'verified', int $rate = 500): User
    {
        $user = User::create(['name' => 'Worker '.$phone, 'phone' => $phone, 'role' => 'worker']);
        $profile = WorkerProfile::create([
            'user_id' => $user->id,
            'village_id' => $this->village->id,
            'daily_rate' => $rate,
            'verification_status' => $status,
            'is_available' => true,
        ]);
        $profile->categories()->attach($category->id);

        return $user;
    }

    public function test_otp_login_creates_a_worker_account_and_returns_a_token(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '9222222222'])->assertOk();

        $response = $this->postJson('/api/v1/auth/otp/verify', [
            'phone' => '9222222222',
            'code' => '123456',
            'role' => 'worker',
            'name' => 'Ramesh',
        ])->assertOk();

        $response->assertJsonStructure(['token', 'user' => ['id', 'role', 'worker_profile']]);
        $this->assertSame('worker', $response->json('user.role'));
        $this->assertDatabaseHas('worker_profiles', ['verification_status' => 'pending']);
    }

    public function test_wrong_otp_is_rejected(): void
    {
        $this->postJson('/api/v1/auth/otp/request', ['phone' => '9222222222'])->assertOk();

        $this->postJson('/api/v1/auth/otp/verify', ['phone' => '9222222222', 'code' => '000000'])
            ->assertStatus(422);
    }

    public function test_individual_booking_full_lifecycle(): void
    {
        $customer = $this->customer();
        $worker = $this->worker('9333333333', $this->electrician, 'verified', 700);

        Sanctum::actingAs($customer);
        $response = $this->postJson('/api/v1/bookings', [
            'type' => 'individual',
            'worker_id' => $worker->id,
            'items' => [['category_id' => $this->electrician->id]],
            'start_date' => now()->addDay()->toDateString(),
            'days' => 2,
            'address_text' => 'Rampur Gaon',
        ])->assertCreated();

        $bookingId = $response->json('data.id');
        $this->assertSame(1400, $response->json('data.estimated_amount'));
        $this->assertSame('pending', $response->json('data.status'));

        Sanctum::actingAs($worker);
        $this->getJson('/api/v1/worker/jobs')->assertOk()->assertJsonCount(1, 'data');
        $this->postJson("/api/v1/bookings/{$bookingId}/accept")
            ->assertOk()->assertJsonPath('data.status', 'confirmed');
        $this->postJson("/api/v1/bookings/{$bookingId}/start")
            ->assertOk()->assertJsonPath('data.status', 'in_progress');
        $this->postJson("/api/v1/bookings/{$bookingId}/complete")
            ->assertOk()->assertJsonPath('data.status', 'completed');
        $this->assertDatabaseHas('payments', ['booking_id' => $bookingId, 'worker_id' => $worker->id, 'amount' => 1400, 'status' => 'pending']);

        $this->postJson("/api/v1/bookings/{$bookingId}/paid", ['method' => 'cash'])->assertOk();
        $this->getJson('/api/v1/worker/earnings')
            ->assertOk()
            ->assertJsonPath('month_earnings', 1400)
            ->assertJsonPath('completed_jobs', 1);

        Sanctum::actingAs($customer);
        $this->postJson("/api/v1/bookings/{$bookingId}/review", ['worker_id' => $worker->id, 'rating' => 5, 'comment' => 'Accha kaam'])
            ->assertCreated();
        $this->postJson("/api/v1/bookings/{$bookingId}/review", ['worker_id' => $worker->id, 'rating' => 4])
            ->assertStatus(422);
        $this->assertDatabaseHas('worker_profiles', ['user_id' => $worker->id, 'rating_count' => 1, 'rating_avg' => 5]);
    }

    public function test_team_booking_is_confirmed_only_when_every_slot_is_filled(): void
    {
        $customer = $this->customer();
        $mason = $this->worker('9444444441', $this->mason, 'verified', 800);
        $helperOne = $this->worker('9444444442', $this->helper);
        $helperTwo = $this->worker('9444444443', $this->helper);

        Sanctum::actingAs($customer);
        $id = $this->postJson('/api/v1/bookings', [
            'type' => 'team',
            'items' => [
                ['category_id' => $this->mason->id, 'quantity' => 1],
                ['category_id' => $this->helper->id, 'quantity' => 2],
            ],
            'start_date' => now()->addDays(2)->toDateString(),
            'days' => 7,
        ])->assertCreated()->assertJsonPath('data.estimated_amount', (800 + 2 * 500) * 7)->json('data.id');

        foreach ([$mason, $helperOne] as $worker) {
            Sanctum::actingAs($worker);
            $this->postJson("/api/v1/bookings/{$id}/accept")->assertOk()->assertJsonPath('data.status', 'pending');
        }

        Sanctum::actingAs($helperTwo);
        $this->postJson("/api/v1/bookings/{$id}/accept")->assertOk()->assertJsonPath('data.status', 'confirmed');

        // A mason cannot take a helper slot once everything is filled.
        $lateMason = $this->worker('9444444449', $this->mason);
        Sanctum::actingAs($lateMason);
        $this->postJson("/api/v1/bookings/{$id}/accept")->assertStatus(422);
    }

    public function test_unverified_worker_cannot_be_booked(): void
    {
        $customer = $this->customer();
        $pending = $this->worker('9555555555', $this->electrician, 'pending');

        Sanctum::actingAs($customer);
        // A direct request to an unverified worker is refused up front.
        $this->postJson('/api/v1/bookings', [
            'type' => 'individual',
            'worker_id' => $pending->id,
            'items' => [['category_id' => $this->electrician->id]],
            'start_date' => now()->addDay()->toDateString(),
        ])->assertStatus(422);
    }

    public function test_declining_a_direct_request_rejects_it_and_customer_can_cancel_pending(): void
    {
        $customer = $this->customer();
        $worker = $this->worker('9666666666', $this->electrician);

        Sanctum::actingAs($customer);
        $first = $this->postJson('/api/v1/bookings', [
            'type' => 'individual',
            'worker_id' => $worker->id,
            'items' => [['category_id' => $this->electrician->id]],
            'start_date' => now()->addDay()->toDateString(),
        ])->assertCreated()->json('data.id');
        $second = $this->postJson('/api/v1/bookings', [
            'type' => 'individual',
            'worker_id' => $worker->id,
            'items' => [['category_id' => $this->electrician->id]],
            'start_date' => now()->addDay()->toDateString(),
        ])->assertCreated()->json('data.id');

        Sanctum::actingAs($worker);
        $this->postJson("/api/v1/bookings/{$first}/decline")->assertOk()->assertJsonPath('data.status', 'rejected');

        Sanctum::actingAs($customer);
        $this->postJson("/api/v1/bookings/{$second}/cancel", ['reason' => 'Plan changed'])
            ->assertOk()->assertJsonPath('data.status', 'cancelled');
    }

    public function test_customer_phone_is_hidden_until_the_worker_accepts(): void
    {
        $customer = $this->customer('9777777777');
        $worker = $this->worker('9888888888', $this->electrician);

        Sanctum::actingAs($customer);
        $id = $this->postJson('/api/v1/bookings', [
            'type' => 'individual',
            'worker_id' => $worker->id,
            'items' => [['category_id' => $this->electrician->id]],
            'start_date' => now()->addDay()->toDateString(),
        ])->assertCreated()->json('data.id');

        Sanctum::actingAs($worker);
        $this->getJson("/api/v1/bookings/{$id}")->assertOk()->assertJsonPath('data.customer.phone', null);

        $this->postJson("/api/v1/bookings/{$id}/accept")->assertOk();
        $this->getJson("/api/v1/bookings/{$id}")->assertOk()->assertJsonPath('data.customer.phone', '9777777777');
    }
}
