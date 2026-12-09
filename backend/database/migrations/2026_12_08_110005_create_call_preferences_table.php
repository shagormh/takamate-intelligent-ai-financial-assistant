<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('call_preferences', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->unique()->constrained()->cascadeOnDelete();
            $table->boolean('enabled')->default(false);
            $table->string('phone_number', 30)->nullable();
            $table->time('preferred_time')->default('21:00:00');
            $table->string('timezone', 64)->default('Asia/Dhaka');
            $table->string('language', 20)->default('bn');
            $table->unsignedTinyInteger('max_retries')->default(2);
            $table->time('quiet_hours_start')->nullable();
            $table->time('quiet_hours_end')->nullable();
            $table->timestamps();
        });
    }
    public function down(): void { Schema::dropIfExists('call_preferences'); }
};
