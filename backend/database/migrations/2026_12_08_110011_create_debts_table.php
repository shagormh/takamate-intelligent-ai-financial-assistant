<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::create('debts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('person_name');
            $table->enum('direction', ['lent','borrowed']);
            $table->unsignedBigInteger('principal_paisa');
            $table->unsignedBigInteger('remaining_paisa');
            $table->date('due_date')->nullable();
            $table->enum('status', ['open','settled','overdue'])->default('open');
            $table->text('note')->nullable();
            $table->timestamps();
        });
    }
    public function down(): void { Schema::dropIfExists('debts'); }
};
