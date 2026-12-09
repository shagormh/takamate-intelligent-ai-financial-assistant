<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('financial_profiles', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->unsignedInteger('monthly_salary');
            $table->unsignedInteger('fixed_expenses');
            $table->unsignedInteger('savings_goal');
            $table->string('language')->default('Bangla');
            $table->boolean('daily_reminder_enabled')->default(true);
            $table->unsignedTinyInteger('reminder_hour')->default(21);
            $table->unsignedTinyInteger('reminder_minute')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('financial_profiles');
    }
};
