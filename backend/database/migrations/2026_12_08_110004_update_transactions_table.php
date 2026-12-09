<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void
    {
        Schema::table('transactions', function (Blueprint $table) {
            $table->foreignId('category_id')->nullable()->after('user_id')->constrained('categories')->nullOnDelete();
            $table->enum('type', ['expense', 'income'])->default('expense')->after('category_id');
            $table->unsignedBigInteger('amount_paisa')->default(0)->after('type');
            $table->text('note')->nullable()->after('title');
            $table->enum('status', ['draft', 'confirmed', 'possible_duplicate', 'rejected', 'voided'])->default('confirmed')->after('source');
            $table->string('client_request_id', 100)->nullable()->after('status');
            $table->enum('created_by', ['user', 'ai', 'system'])->default('user')->after('client_request_id');
            $table->timestamp('confirmed_at')->nullable()->after('created_by');
            $table->timestamp('voided_at')->nullable()->after('confirmed_at');
            $table->index(['user_id', 'occurred_at']);
            $table->index(['user_id', 'status']);
            $table->index(['user_id', 'type', 'occurred_at']);
            $table->unique(['user_id', 'client_request_id']);
        });
    }
    public function down(): void
    {
        Schema::table('transactions', function (Blueprint $table) {
            $table->dropUnique(['user_id', 'client_request_id']);
            $table->dropIndex(['user_id', 'occurred_at']);
            $table->dropIndex(['user_id', 'status']);
            $table->dropIndex(['user_id', 'type', 'occurred_at']);
            $table->dropConstrainedForeignId('category_id');
            $table->dropColumn(['type','amount_paisa','note','status','client_request_id','created_by','confirmed_at','voided_at']);
        });
    }
};
