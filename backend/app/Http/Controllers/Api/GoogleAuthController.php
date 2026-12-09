<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;

class GoogleAuthController extends Controller
{
    public function login(Request $request)
    {
        $data = $request->validate([
            'id_token' => 'required|string',
        ]);

        // Verify token with Google (MVP). For production, also verify audience/client_id.
        $google = Http::get('https://oauth2.googleapis.com/tokeninfo', [
            'id_token' => $data['id_token'],
        ]);

        if (!$google->ok()) {
            return response()->json(['message' => 'Invalid Google token'], 401);
        }

        $payload = $google->json();
        $email = $payload['email'] ?? null;
        $name = $payload['name'] ?? ($payload['email'] ?? 'Google User');

        if (!$email) {
            return response()->json(['message' => 'Google account email not found'], 422);
        }

        $user = User::firstOrCreate(
            ['email' => $email],
            ['name' => $name, 'password' => Hash::make(Str::random(32))]
        );

        $token = $user->createToken('api')->plainTextToken;
        return response()->json(['user' => $user, 'token' => $token]);
    }
}
