<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('categories', function (Blueprint $table) {
            $table->id();
            $table->string('slug')->unique();
            $table->string('name_en');
            $table->string('name_hi');
            $table->string('icon', 40)->default('briefcase');
            $table->unsignedInteger('default_daily_rate')->default(0);
            $table->boolean('is_active')->default(true);
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->timestamps();
        });

        Schema::create('otp_codes', function (Blueprint $table) {
            $table->id();
            $table->string('phone', 15)->index();
            $table->string('code_hash');
            $table->timestamp('expires_at');
            $table->unsignedTinyInteger('attempts')->default(0);
            $table->timestamps();
        });

        Schema::create('worker_profiles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->nullable()->constrained()->nullOnDelete();
            $table->unsignedTinyInteger('experience_years')->default(0);
            $table->unsignedInteger('daily_rate')->default(0);
            $table->text('bio')->nullable();
            $table->boolean('is_available')->default(true);
            // not_submitted | pending | verified | rejected
            $table->string('verification_status', 20)->default('pending')->index();
            $table->decimal('rating_avg', 3, 2)->default(0);
            $table->unsignedInteger('rating_count')->default(0);
            $table->unsignedSmallInteger('service_radius_km')->default(10);
            $table->timestamps();
        });

        Schema::create('category_worker_profile', function (Blueprint $table) {
            $table->id();
            $table->foreignId('worker_profile_id')->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('daily_rate')->nullable();
            $table->unique(['worker_profile_id', 'category_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('category_worker_profile');
        Schema::dropIfExists('worker_profiles');
        Schema::dropIfExists('otp_codes');
        Schema::dropIfExists('categories');
    }
};
