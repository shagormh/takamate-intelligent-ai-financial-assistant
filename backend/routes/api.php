<?php

use App\Http\Controllers\Api\AiMentorController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CategoryController;
use App\Http\Controllers\Api\ConversationController;
use App\Http\Controllers\Api\ConsentController;
use App\Http\Controllers\Api\DebtController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\SavingsGoalController;
use App\Http\Controllers\Api\DashboardController;
use App\Http\Controllers\Api\GoogleAuthController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\TransactionController;
use App\Http\Controllers\Api\UserController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => response()->json([
    'ok' => true,
    'app' => 'TakaMate',
    'message' => 'TakaMate API running. Use /api/health or app endpoints.',
]));

Route::get('/health', fn () => response()->json(['ok' => true, 'app' => 'TakaMate']));

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);
Route::post('/auth/google', [GoogleAuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function () {
    Route::get('/user', [UserController::class, 'show']);
    Route::put('/user', [UserController::class, 'update']);
    Route::put('/user/password', [UserController::class, 'updatePassword']);
    Route::delete('/user', [UserController::class, 'destroy']);
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/profile', [ProfileController::class, 'show']);
    Route::put('/profile', [ProfileController::class, 'update']);

    Route::apiResource('transactions', TransactionController::class);
    Route::get('/categories', [CategoryController::class, 'index']);
    Route::post('/categories', [CategoryController::class, 'store']);
    Route::delete('/categories/{category}', [CategoryController::class, 'destroy']);
    Route::get('/dashboard/summary', [DashboardController::class, 'summary']);
    Route::post('/ai/chat', [AiMentorController::class, 'chat']);
    Route::get('/ai/models', [AiMentorController::class, 'models']);
    Route::get('/ai/conversations', [ConversationController::class, 'index']);
    Route::post('/ai/conversations', [ConversationController::class, 'store']);
    Route::delete('/ai/conversations/{conversation}', [ConversationController::class, 'destroy']);
    Route::get('/ai/history', [AiMentorController::class, 'history']);
    Route::post('/ai/history', [AiMentorController::class, 'saveMessage']);
    Route::delete('/ai/history', [AiMentorController::class, 'clearHistory']);
    Route::delete('/ai/history/{message}', [AiMentorController::class, 'destroyMessage']);

    Route::get('/savings-goals', [SavingsGoalController::class, 'index']);
    Route::post('/savings-goals', [SavingsGoalController::class, 'store']);
    Route::put('/savings-goals/{savingsGoal}', [SavingsGoalController::class, 'update']);
    Route::delete('/savings-goals/{savingsGoal}', [SavingsGoalController::class, 'destroy']);

    Route::get('/debts', [DebtController::class, 'index']);
    Route::post('/debts', [DebtController::class, 'store']);
    Route::put('/debts/{debt}', [DebtController::class, 'update']);
    Route::delete('/debts/{debt}', [DebtController::class, 'destroy']);
    Route::post('/debts/{debt}/payments', [DebtController::class, 'storePayment']);

    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::post('/notifications/{notification}/read', [NotificationController::class, 'markRead']);

    Route::get('/consents', [ConsentController::class, 'index']);
    Route::put('/consents', [ConsentController::class, 'update']);
});
