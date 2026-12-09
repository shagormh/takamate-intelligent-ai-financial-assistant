<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('financial_profiles', function (Blueprint $table) {
            $table->unsignedBigInteger('monthly_salary_paisa')->default(0)->after('user_id');
            $table->unsignedBigInteger('fixed_expenses_paisa')->default(0)->after('monthly_salary_paisa');
            $table->unsignedBigInteger('savings_goal_paisa')->default(0)->after('fixed_expenses_paisa');
            $table->char('currency', 3)->default('BDT')->after('savings_goal_paisa');
            $table->string('timezone', 64)->default('Asia/Dhaka')->after('language');
            $table->timestamp('onboarding_completed_at')->nullable()->after('timezone');
            $table->unique('user_id');
        });
    }
    public function down(): void
    {
        Schema::table('financial_profiles', function (Blueprint $table) {
            $table->dropUnique(['user_id']);
            $table->dropColumn(['monthly_salary_paisa','fixed_expenses_paisa','savings_goal_paisa','currency','timezone','onboarding_completed_at']);
        });
    }
};
