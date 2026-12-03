<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('phone', 15)->nullable()->unique()->after('name');
            $table->string('role', 20)->default('customer')->index();
            $table->string('language', 8)->default('hi');
            $table->boolean('is_active')->default(true);
            // Plain indexed column (no FK) so the alter works on every database driver.
            $table->unsignedBigInteger('village_id')->nullable()->index();
        });

        // Phone + OTP users have no email or password.
        Schema::table('users', function (Blueprint $table) {
            $table->string('email')->nullable()->change();
            $table->string('password')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['phone', 'role', 'language', 'is_active', 'village_id']);
        });
    }
};
