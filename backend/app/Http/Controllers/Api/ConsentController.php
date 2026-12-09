<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\UserConsent;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;

class ConsentController extends Controller
{
    public function index(Request $request)
    {
        return response()->json(UserConsent::where('user_id', $request->user()->id)->get());
    }

    public function update(Request $request)
    {
        $data = $request->validate([
            'type' => 'required|string|max:100',
            'granted' => 'required|boolean',
        ]);

        $consent = UserConsent::updateOrCreate(
            ['user_id' => $request->user()->id, 'type' => $data['type']],
            [
                'granted' => $data['granted'],
                'granted_at' => $data['granted'] ? Carbon::now() : null,
                'revoked_at' => $data['granted'] ? null : Carbon::now(),
            ]
        );

        return response()->json($consent);
    }
}
