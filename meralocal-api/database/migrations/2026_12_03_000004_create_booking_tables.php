<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('bookings', function (Blueprint $table) {
            $table->id();
            $table->foreignId('customer_id')->constrained('users')->cascadeOnDelete();
            // Set for a request to one specific worker; null for an open team request.
            $table->foreignId('target_worker_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('type', 12)->default('individual'); // individual | team
            $table->foreignId('village_id')->nullable()->constrained()->nullOnDelete();
            $table->string('address_text')->nullable();
            $table->text('description')->nullable();
            $table->date('start_date');
            $table->string('start_time', 5)->default('08:00');
            $table->unsignedSmallInteger('days')->default(1);
            // pending | confirmed | in_progress | completed | cancelled | rejected | disputed
            $table->string('status', 20)->default('pending')->index();
            $table->unsignedInteger('estimated_amount')->default(0);
            $table->string('cancelled_reason')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();
        });

        Schema::create('booking_items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained();
            $table->unsignedSmallInteger('quantity');
            $table->unsignedInteger('daily_rate');
        });

        // A worker who accepted a booking (one row per filled slot).
        Schema::create('booking_workers', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignId('worker_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('category_id')->constrained();
            $table->unsignedInteger('daily_rate');
            $table->timestamps();
            $table->unique(['booking_id', 'worker_id']);
        });

        Schema::create('booking_declines', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignId('worker_id')->constrained('users')->cascadeOnDelete();
            $table->timestamps();
            $table->unique(['booking_id', 'worker_id']);
        });

        Schema::create('booking_status_histories', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->string('from_status', 20)->nullable();
            $table->string('to_status', 20);
            $table->foreignId('changed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('remarks')->nullable();
            $table->timestamps();
        });

        Schema::create('reviews', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignId('customer_id')->constrained('users')->cascadeOnDelete();
            $table->foreignId('worker_id')->constrained('users')->cascadeOnDelete();
            $table->unsignedTinyInteger('rating');
            $table->text('comment')->nullable();
            $table->timestamps();
            $table->unique(['booking_id', 'worker_id']);
        });

        Schema::create('payments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('booking_id')->constrained()->cascadeOnDelete();
            $table->foreignId('worker_id')->constrained('users')->cascadeOnDelete();
            $table->unsignedInteger('amount');
            $table->string('method', 10)->nullable(); // cash | upi
            $table->string('status', 10)->default('pending'); // pending | paid
            $table->timestamp('paid_at')->nullable();
            $table->timestamps();
            $table->unique(['booking_id', 'worker_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('payments');
        Schema::dropIfExists('reviews');
        Schema::dropIfExists('booking_status_histories');
        Schema::dropIfExists('booking_declines');
        Schema::dropIfExists('booking_workers');
        Schema::dropIfExists('booking_items');
        Schema::dropIfExists('bookings');
    }
};
