<?php
// À copier dans : app/Http/Controllers/TobyPhotoController.php

namespace App\Http\Controllers;

use App\Models\Toby;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

/**
 * Galerie de photos d'un Toby, gérée directement depuis le site
 * (ajout/remplacement/suppression) — indépendamment des photos envoyées
 * par le téléphone (SyncController::uploadPhoto) : les deux écrivent dans
 * la même table `mobile_toby_photo`, mais le téléphone ne retélécharge
 * jamais ce qui est fait ici. La galerie complète (photos du téléphone +
 * du site confondues) vit uniquement sur le serveur.
 *
 * Fichiers stockés dans `storage/app/toby-photos/<id_toby>/`, jamais dans
 * `public/` : `storage/` n'est accessible par aucune URL directe, quelle
 * que soit l'organisation réelle du document racine sur cet hébergement
 * (inconnue, et pas vérifiable sans accès shell) — les photos sont donc
 * toujours servies via la route dédiée (MobileDataController::photo),
 * jamais comme un fichier statique.
 *
 * Protégé par `TeamTech`, comme les autres écritures du site
 * (toby.create, toby.edit, toby.delete...) — voir routes/web.php.
 */
class TobyPhotoController extends Controller
{
    private const MAX_KO = 8192; // 8 Mo : une photo non compressée (site), large marge.

    /** Type MIME réel du fichier → extension autorisée, jamais l'inverse —
     * voir la même remarque dans SyncController::uploadPhoto. La règle de
     * validation `image` ci-dessous vérifie déjà le contenu, mais l'extension
     * de stockage ne doit jamais venir du nom donné par le client non plus. */
    private const IMAGE_EXTENSIONS = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/webp' => 'webp',
    ];

    public function store(Request $request, string $id): RedirectResponse
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $request->validate(['photo' => 'required|image|max:' . self::MAX_KO]);

        $filename = $this->saveFile($request, $toby->IDS_Toby);

        DB::table('mobile_toby_photo')->insert([
            'id_toby' => $toby->IDS_Toby,
            'chemin' => $filename,
            'created_at' => now(),
            'updated_at' => now(),
        ]);

        return back()->with('sary_status', 'Voaray ny sary.');
    }

    public function update(Request $request, string $id, int $photo): RedirectResponse
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $request->validate(['photo' => 'required|image|max:' . self::MAX_KO]);

        $row = DB::table('mobile_toby_photo')
            ->where('id', $photo)
            ->where('id_toby', $toby->IDS_Toby)
            ->first();
        if (!$row) {
            abort(404);
        }

        $filename = $this->saveFile($request, $toby->IDS_Toby);
        DB::table('mobile_toby_photo')->where('id', $photo)->update([
            'chemin' => $filename,
            'updated_at' => now(),
        ]);
        $this->deleteFile($toby->IDS_Toby, $row->chemin);

        return back()->with('sary_status', 'Voasolo ny sary.');
    }

    public function destroy(string $id, int $photo): RedirectResponse
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $row = DB::table('mobile_toby_photo')
            ->where('id', $photo)
            ->where('id_toby', $toby->IDS_Toby)
            ->first();
        if ($row) {
            DB::table('mobile_toby_photo')->where('id', $photo)->delete();
            $this->deleteFile($toby->IDS_Toby, $row->chemin);
        }

        return back()->with('sary_status', 'Voafafa ny sary.');
    }

    /** Nom de fichier seul (ex. "ab12cd.jpg"), stocké tel quel en base ; le
     * dossier (par Toby) se reconstruit à partir de `id_toby`, une colonne
     * à part sur la même ligne. */
    private function saveFile(Request $request, int $idToby): string
    {
        $file = $request->file('photo');
        $ext = self::IMAGE_EXTENSIONS[$file->getMimeType()] ?? null;
        if ($ext === null) {
            abort(422, "ce fichier n'est pas une image");
        }

        $dir = storage_path("app/toby-photos/$idToby");
        if (!is_dir($dir)) {
            mkdir($dir, 0755, true);
        }
        $filename = Str::random(20) . '.' . $ext;
        $file->move($dir, $filename);
        return $filename;
    }

    private function deleteFile(int $idToby, string $filename): void
    {
        $full = storage_path("app/toby-photos/$idToby/$filename");
        if (is_file($full)) {
            unlink($full);
        }
    }
}
