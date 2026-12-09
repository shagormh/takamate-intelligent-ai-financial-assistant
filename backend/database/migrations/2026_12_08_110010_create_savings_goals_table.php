<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('savings_goals', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            $table->unsignedBigInteger('target_amount_paisa');
            $table->unsignedBigInteger('saved_amount_paisa')->default(0);
            $table->date('target_date')->nullable();
            $table->enum('status', ['active','completed','paused','cancelled'])->default('active');
            $table->timestamps();
        });
    }
    public function down(): void { Schema::dropIfExists('savings_goals'); }
};
