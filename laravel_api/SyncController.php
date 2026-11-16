<?php
// À copier dans : app/Http/Controllers/SyncController.php

namespace App\Http\Controllers;

use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

/**
 * Réception des données saisies sur l'app mobile (présences, formations,
 * malades, biens), envoyées manuellement par le gérant depuis le bouton
 * « Alefa ». Chaque ligne porte un `uuid` : la renvoyer (après une coupure
 * réseau, par exemple) met à jour la même ligne au lieu d'en créer une autre.
 *
 * Un seul lot par requête, dans une transaction : soit tout est enregistré,
 * soit rien ne l'est, pour ne jamais laisser la base à moitié remplie.
 */
class SyncController extends Controller
{
    /** Colonnes acceptées par table : liste fermée, jamais de colonne libre. */
    private const TABLES = [
        'malade' => [
            'nom', 'age', 'adresse', 'sexe', 'situation_familiale',
            'nombre_enfants', 'profession', 'nom_fiangonana', 'mpandray',
            'efa_nanaovana_asa', 'dinika_fandraisana', 'date_entree', 'date_sortie',
        ],
        'bien_permanent' => ['nom', 'description', 'date_acquisition'],
        'bien_non_permanent' => [
            'nom', 'description', 'nom_donateur', 'date_entree', 'date_sortie',
        ],
        'presence_mpiandry' => ['id_mpiandry', 'date_entree', 'date_sortie'],
        'formation' => ['titre', 'date_debut', 'date_fin'],
        'presence_formation' => ['formation_uuid', 'id_mpiandry', 'date'],
        'toby_tantara' => [
            'niorenana', 'anarana', 'tenin_andriamanitra', 'isan_keritaona',
            'mampiavaka',
        ],
        'birao' => [
            'poste', 'anarana', 'fitandremana', 'contact', 'mpitandrina',
            'mpiandry',
        ],
        'dirigeant_toby' => [
            'anarana', 'fitandremana', 'contact', 'mpitandrina', 'mpiandry',
            'date_debut', 'date_fin',
        ],
        'type_adidy' => [
            'nom', 'unite', 'periodicite', 'cible', 'cible_repetee', 'est_argent',
            'pour', 'actif',
        ],
        'adidy_versement' => [
            'type_adidy_uuid', 'id_mpiandry', 'id_fiangonana', 'montant', 'date',
            'mois_concerne',
        ],
        'depense' => ['montant', 'motif', 'date'],
        // versement_uuid : rentrée créée par un adidy en argent (NULL sinon).
        'entree_financiere' => [
            'malade_uuid', 'versement_uuid', 'mois_concerne', 'nom', 'motif',
            'montant', 'date',
        ],
        'financement_config' => ['montant_loyer_mensuel', 'montant_droit_admission'],
    ];

    /** Colonnes date/heure : le téléphone envoie de l'ISO 8601
     * (`2026-09-28T08:00:00Z`), MySQL attend `Y-m-d H:i:s` ou `Y-m-d`. */
    private const DATETIME_COLUMNS = ['date_entree', 'date_sortie']; // DATETIME (heure)
    private const DATE_COLUMNS = [
        'date_acquisition', 'date_debut', 'date_fin', 'date', 'niorenana',
    ]; // DATE seul
    // "date_entree"/"date_sortie" sont DATETIME pour presence_mpiandry mais DATE
    // pour malade et bien_non_permanent ; distingué par table ci-dessous.
    private const DATE_ONLY_TABLES = ['malade', 'bien_permanent', 'bien_non_permanent'];

    /** Voir `uploadPhoto()` : type MIME réel du fichier → extension autorisée,
     * jamais l'inverse (jamais faire confiance au nom donné par le client). */
    private const IMAGE_EXTENSIONS = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];

    public function receive(Request $request): JsonResponse
    {
        $idToby = (int) $request->input('id_toby');
        if ($idToby <= 0) {
            return response()->json(['message' => 'id_toby manquant'], 422);
        }
        if (!DB::table('s_toby')->where('IDS_Toby', $idToby)->exists()) {
            return response()->json(['message' => 'Toby inconnu'], 422);
        }

        $accepted = [];

        DB::beginTransaction();
        try {
            foreach (self::TABLES as $key => $columns) {
                $rows = $request->input($key, []);
                if (!is_array($rows)) {
                    throw new \InvalidArgumentException("\"$key\" doit être une liste");
                }
                $accepted[$key] = [];
                foreach ($rows as $row) {
                    if (!is_array($row) || !preg_match(
                        '/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i',
                        (string) ($row['uuid'] ?? '')
                    )) {
                        throw new \InvalidArgumentException("uuid invalide dans \"$key\"");
                    }

                    $data = ['id_toby' => $idToby, 'updated_at' => now()];
                    foreach ($columns as $c) {
                        if (!array_key_exists($c, $row) || $row[$c] === null) {
                            continue;
                        }
                        $data[$c] = $this->normalizeDate($key, $c, $row[$c]);
                    }

                    $table = 'mobile_' . $key;
                    if (!DB::table($table)->where('uuid', $row['uuid'])->exists()) {
                        $data['created_at'] = now();
                    }
                    DB::table($table)->updateOrInsert(['uuid' => $row['uuid']], $data);
                    $accepted[$key][] = $row['uuid'];
                }
            }
            DB::commit();
        } catch (\Throwable $e) {
            DB::rollBack();
            // 500 : le téléphone comprend qu'il doit réessayer plus tard,
            // sans qu'aucune ligne n'ait été enregistrée entre-temps.
            return response()->json(['message' => 'Erreur : ' . $e->getMessage()], 500);
        }

        return response()->json(['accepted' => $accepted]);
    }

    /**
     * Réception d'une photo du Toby (`POST /api/mobile/toby-photo`), en
     * `multipart/form-data` — pas de JSON, c'est un fichier binaire, donc
     * hors du mécanisme `TABLES`/`receive()` ci-dessus. Toujours un ajout,
     * jamais une mise à jour : chaque photo du téléphone a son propre
     * `uuid`, généré une seule fois avant l'envoi ; le renvoyer après une
     * coupure réseau est donc idempotent (ignoré silencieusement s'il est
     * déjà reçu), sans jamais créer de doublon. Le téléphone supprime sa
     * copie locale dès que cet appel réussit (voir `TobyPhotoService` côté
     * app) : cette table est la seule à conserver la photo.
     */
    public function uploadPhoto(Request $request): JsonResponse
    {
        $idToby = (int) $request->input('id_toby');
        if ($idToby <= 0) {
            return response()->json(['message' => 'id_toby manquant'], 422);
        }
        if (!DB::table('s_toby')->where('IDS_Toby', $idToby)->exists()) {
            return response()->json(['message' => 'Toby inconnu'], 422);
        }

        $uuid = (string) $request->input('uuid');
        if (!preg_match(
            '/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i',
            $uuid
        )) {
            return response()->json(['message' => 'uuid invalide'], 422);
        }
        if (DB::table('mobile_toby_photo')->where('uuid', $uuid)->exists()) {
            return response()->json(['ok' => true]); // déjà reçue : rien à refaire.
        }

        $file = $request->file('photo');
        if (!$file || !$file->isValid()) {
            return response()->json(['message' => 'photo manquante ou invalide'], 422);
        }
        // Vérifier le contenu réel (getMimeType() inspecte le fichier, pas le
        // nom donné par le client) et dériver l'extension de ce contenu
        // plutôt que du nom fourni : jamais faire confiance au client.
        $ext = self::IMAGE_EXTENSIONS[$file->getMimeType()] ?? null;
        if ($ext === null) {
            return response()->json(['message' => 'ce fichier n\'est pas une image'], 422);
        }

        // Dans storage/app/ (jamais dans public/) : un dossier par Toby, un
        // nom de fichier basé sur l'uuid (déjà vérifié unique ci-dessus).
        // storage/ n'est accessible par aucune URL directe, quelle que soit
        // l'organisation réelle du document racine sur cet hébergement — les
        // photos ne sont donc servies que via la route dédiée
        // (MobileDataController::photo), jamais comme un fichier statique.
        $dir = storage_path("app/toby-photos/$idToby");
        if (!is_dir($dir)) {
            mkdir($dir, 0755, true);
        }
        $filename = $uuid . '.' . $ext;
        $file->move($dir, $filename);

        DB::table('mobile_toby_photo')->insert([
            'uuid' => $uuid,
            'id_toby' => $idToby,
            'chemin' => $filename,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return response()->json(['ok' => true]);
    }

    /**
     * Renvoie tout ce que ce Toby a déjà synchronisé, table par table — sert
     * à restaurer les données sur un téléphone neuf (perdu, cassé, app
     * réinstallée) : rien d'autre ne permet de les récupérer, l'app ne
     * retélécharge jamais ses propres données après les avoir envoyées.
     * Déclenché à la main par le gérant (bouton « Restaurer » dans Alefa),
     * jamais automatique.
     */
    public function restore(Request $request): JsonResponse
    {
        $idToby = (int) $request->input('id_toby');
        if ($idToby <= 0) {
            return response()->json(['message' => 'id_toby manquant'], 422);
        }
        if (!DB::table('s_toby')->where('IDS_Toby', $idToby)->exists()) {
            return response()->json(['message' => 'Toby inconnu'], 422);
        }

        $result = [];
        foreach (self::TABLES as $key => $columns) {
            $table = 'mobile_' . $key;
            $rows = DB::table($table)->where('id_toby', $idToby)->get(['uuid', ...$columns]);
            $result[$key] = $rows->map(function ($row) use ($key, $columns) {
                $row = (array) $row;
                foreach ($columns as $c) {
                    if ($row[$c] !== null) {
                        $row[$c] = $this->denormalizeDate($key, $c, $row[$c]);
                    }
                }
                return $row;
            })->values()->all();
        }

        return response()->json($result);
    }

    /** Convertit une date envoyée par le téléphone au format attendu par MySQL. */
    private function normalizeDate(string $table, string $column, mixed $value): mixed
    {
        $isDateColumn = in_array($column, self::DATE_COLUMNS, true)
            || (in_array($column, self::DATETIME_COLUMNS, true)
                && in_array($table, self::DATE_ONLY_TABLES, true));
        $isDateTimeColumn = in_array($column, self::DATETIME_COLUMNS, true)
            && !in_array($table, self::DATE_ONLY_TABLES, true);

        if (!$isDateColumn && !$isDateTimeColumn) {
            return $value;
        }
        try {
            $parsed = Carbon::parse($value);
        } catch (\Throwable) {
            throw new \InvalidArgumentException(
                sprintf('date invalide pour "%s.%s" : "%s"', $table, $column, $value)
            );
        }
        return $isDateTimeColumn ? $parsed->format('Y-m-d H:i:s') : $parsed->format('Y-m-d');
    }

    /** Inverse de `normalizeDate` pour les colonnes DATETIME seulement : le
     * DATETIME MySQL naïf ("2026-09-28 08:00:00") redevient l'ISO 8601 UTC
     * ("2026-09-28T08:00:00Z") que le téléphone sait reparser correctement
     * (sans le "Z", Dart l'interpréterait comme une heure locale, pas UTC). */
    private function denormalizeDate(string $table, string $column, mixed $value): mixed
    {
        $isDateTimeColumn = in_array($column, self::DATETIME_COLUMNS, true)
            && !in_array($table, self::DATE_ONLY_TABLES, true);
        if (!$isDateTimeColumn) {
            return $value;
        }
        return str_replace(' ', 'T', (string) $value) . 'Z';
    }
}
