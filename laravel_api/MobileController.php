<?php
// À copier dans : app/Http/Controllers/MobileController.php

namespace App\Http\Controllers;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Endpoints de données de référence pour l'app mobile Toby (lecture seule).
 * Les alias SQL forment le contrat JSON avec l'app : ils correspondent
 * aux colonnes des tables locales SQLite (lib/database/database_helper.dart).
 */
class MobileController extends Controller
{
    private const DEFAULT_LIMIT = 2000;
    private const MAX_LIMIT = 5000;

    /** Liste des Toby pour l'écran de configuration (petite liste, sans pagination). */
    public function toby(): JsonResponse
    {
        $rows = DB::table('s_toby')
            ->leftJoin('s_sinoda', 's_sinoda.NumeroSinoda', '=', 's_toby.Num_Sinoda')
            ->orderBy('s_toby.NomToby')
            ->get([
                's_toby.IDS_Toby as id_toby',
                's_toby.NomToby as nom',
                's_toby.Num_Sinoda as num_sinoda',
                's_sinoda.NomSinoda as nom_sinoda',
            ]);

        return $this->json(['data' => $rows]);
    }

    /** Tous les mpiandry, sans la photo (`sary`), pagination par curseur `after_id`. */
    public function mpiandry(Request $request): JsonResponse
    {
        return $this->page($request, 's_mpiandry', 'IDS_Mpiandry', 'id_mpiandry', [
            'IDS_Mpiandry as id_mpiandry',
            'NumeroMpiandry as numero_mpiandry',
            'Foibe as foibe',
            'NumCarte as num_carte',
            'CodeSinoda as code_sinoda',
            'Num_Sinoda as num_sinoda',
            'Nom_Fiangonana as nom_fiangonana',
            'Nom as nom',
            'Prenom as prenom',
            'DateNaissance as date_naissance',
            'LieuNaissance as lieu_naissance',
            'Pere as pere',
            'Mere as mere',
            'Adresse as adresse',
            'Telephone as telephone',
            'Email as email',
            'Facebook as facebook',
            'Etude as etude',
            'Profession as profession',
            'FiangonanaNiaviana as fiangonana_niaviana',
            'FiangonanaIvavahana as fiangonana_ivavahana',
            'DateMpandray as date_mpandray',
            'DateMpandray2 as date_mpandray2',
            'DateMpiandry as date_mpiandry',
            'LieuMpiandry as lieu_mpiandry',
            'DateMpiandry2 as date_mpiandry2',
            'LieuMpiandry2 as lieu_mpiandry2',
            'AndraikitraFiang as andraikitra_fiangonana',
            'AndraikitraSafif as andraikitra_safif',
            'DateMpitoriteny as date_mpitoriteny',
            'DateKatekista as date_katekista',
            'Fanomezampahasoavana as fanomezam_pahasoavana',
            'verrouiller',
            'updated_at',
        ]);
    }

    /** Toutes les Fiangonana, pagination par curseur `after_id`. */
    public function fiangonana(Request $request): JsonResponse
    {
        return $this->page($request, 's_fiangonana', 'IDS_Fiangonana', 'id_fiangonana', [
            'IDS_Fiangonana as id_fiangonana',
            'Num_Sinoda as num_sinoda',
            'Nom as nom',
            'Nom_Fiangonana as nom_fiangonana',
            'Mpitandrina as mpitandrina',
            'ContactMpitandrina as contact_mpitandrina',
            'Faritra as faritra',
            'updated_at',
        ]);
    }

    /**
     * Pagination par curseur : `?after_id=<dernier id reçu>&limit=<n>`.
     * `next_after_id` vaut null quand la dernière page est atteinte.
     *
     * `?since=<Y-m-d H:i:s>` (optionnel) : ne renvoie que les lignes
     * modifiées depuis cette date (`updated_at > since`, strictement — voir
     * plus bas), pour une actualisation incrémentale après le téléchargement
     * initial complet. Sans ce paramètre, comportement inchangé (tout, comme
     * avant).
     */
    private function page(Request $request, string $table, string $pk, string $idAlias, array $columns): JsonResponse
    {
        $limit = max(1, min((int) $request->query('limit', self::DEFAULT_LIMIT), self::MAX_LIMIT));
        $after = (int) $request->query('after_id', 0);
        $since = $request->query('since');

        $query = DB::table($table)->where($pk, '>', $after);
        if ($since) {
            // Strictement '>', pas '>=' : le téléphone renvoie comme nouveau
            // repère le plus grand updated_at reçu, donc '>=' réinclurait
            // indéfiniment la ligne qui a défini ce repère (bug observé :
            // le rafraîchissement renvoyait toujours les mêmes lignes).
            $query->where('updated_at', '>', $since);
        }

        $rows = $query->orderBy($pk)->limit($limit)->get($columns);

        $next = $rows->count() === $limit ? $rows->last()->{$idAlias} : null;

        return $this->json(['data' => $rows, 'next_after_id' => $next]);
    }

    /** Les données historiques peuvent contenir de l'UTF-8 invalide : on le remplace au lieu d'échouer. */
    private function json(array $payload): JsonResponse
    {
        return response()->json($payload, 200, [], JSON_INVALID_UTF8_SUBSTITUTE);
    }
}
