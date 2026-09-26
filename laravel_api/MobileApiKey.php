<?php
// À copier dans : app/Http/Middleware/MobileApiKey.php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Protège les endpoints /api/mobile/* par une clé fixe envoyée dans
 * l'en-tête `X-API-Key`. Si aucune clé n'est configurée côté serveur,
 * tout est refusé.
 */
class MobileApiKey
{
    public function handle(Request $request, Closure $next): Response
    {
        $expected = (string) config('services.mobile.key');
        $given = (string) $request->header('X-API-Key');

        if ($expected === '' || !hash_equals($expected, $given)) {
            return response()->json(['message' => 'Unauthorized'], 401);
        }

        return $next($request);
    }
}
