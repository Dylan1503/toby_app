<?php
// À copier dans : app/Http/Controllers/MobileDataController.php

namespace App\Http\Controllers;

use App\Models\Toby;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

/**
 * Consultation en lecture seule des données envoyées par l'application
 * mobile Toby (tables mobile_*), filtrées pour un seul Toby. Aucune
 * écriture ici — uniquement de l'affichage, protégé par le même middleware
 * `auth` que le reste du site (pas de TeamTech/TeamSaisie : c'est de la
 * consultation pure, comme toby.show).
 *
 * Chaque section qui peut s'accumuler au fil des années (présences,
 * versements, dépenses...) est paginée séparément, avec son propre nom de
 * paramètre d'URL (?malades=2, ?pm=3...) pour que les pagineurs ne se
 * marchent pas dessus sur une même page. Birao (7 postes fixes), Tantara et
 * la config Financement ne grossissent jamais : pas de pagination là.
 */
class MobileDataController extends Controller
{
    private const PER_PAGE = 25;

    public function index(string $id): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $malades = DB::table('mobile_malade')
            ->where('id_toby', $idToby)
            ->orderByDesc('date_entree')
            ->paginate(self::PER_PAGE, ['*'], 'malades');

        // date_entree/date_sortie sont les seules colonnes de toute la base à
        // porter une vraie heure (pas juste un jour) : stockées par le
        // téléphone en UTC pur (DateTime.now().toUtc()), jamais en heure
        // locale — l'app ne convertit qu'à l'affichage. Cette page doit faire
        // pareil, sinon un scan fait à 11h00 à Madagascar (UTC+3) semble
        // avoir eu lieu à 08h00.
        $presencesMpiandry = DB::table('mobile_presence_mpiandry as p')
            ->join('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'p.id_mpiandry')
            ->where('p.id_toby', $idToby)
            ->orderByDesc('p.date_entree')
            ->paginate(self::PER_PAGE, [
                'p.*',
                'm.Nom as mpiandry_nom',
                'm.Prenom as mpiandry_prenom',
                'm.NumCarte as mpiandry_num_carte',
            ], 'pm')
            ->through(function ($row) {
                $row->date_entree_mg = self::toMadagascar($row->date_entree);
                $row->date_sortie_mg = self::toMadagascar($row->date_sortie);
                return $row;
            });

        $formations = DB::table('mobile_formation')
            ->where('id_toby', $idToby)
            ->orderByDesc('date_debut')
            ->paginate(self::PER_PAGE, ['*'], 'formations');

        $presencesFormation = DB::table('mobile_presence_formation as p')
            ->join('mobile_formation as f', 'f.uuid', '=', 'p.formation_uuid')
            ->join('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'p.id_mpiandry')
            ->where('p.id_toby', $idToby)
            ->orderByDesc('p.date')
            ->paginate(self::PER_PAGE, [
                'p.*',
                'f.titre as formation_titre',
                'm.Nom as mpiandry_nom',
                'm.Prenom as mpiandry_prenom',
            ], 'pf');

        $biensPermanents = DB::table('mobile_bien_permanent')
            ->where('id_toby', $idToby)
            ->orderByDesc('date_acquisition')
            ->paginate(self::PER_PAGE, ['*'], 'bp');

        $biensNonPermanents = DB::table('mobile_bien_non_permanent')
            ->where('id_toby', $idToby)
            ->orderByDesc('date_entree')
            ->paginate(self::PER_PAGE, ['*'], 'bnp');

        $typesAdidy = DB::table('mobile_type_adidy')
            ->where('id_toby', $idToby)
            ->orderBy('nom')
            ->paginate(self::PER_PAGE, ['*'], 'ta');

        $versementsAdidy = DB::table('mobile_adidy_versement as v')
            ->join('mobile_type_adidy as t', 't.uuid', '=', 'v.type_adidy_uuid')
            ->leftJoin('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'v.id_mpiandry')
            ->leftJoin('s_fiangonana as fi', 'fi.IDS_Fiangonana', '=', 'v.id_fiangonana')
            ->where('v.id_toby', $idToby)
            ->orderByDesc('v.date')
            ->paginate(self::PER_PAGE, [
                'v.*',
                't.nom as type_nom',
                't.unite as type_unite',
                'm.Nom as mpiandry_nom',
                'm.Prenom as mpiandry_prenom',
                'fi.Nom_Fiangonana as fiangonana_nom',
            ], 'va');

        $depenses = DB::table('mobile_depense')
            ->where('id_toby', $idToby)
            ->orderByDesc('date')
            ->paginate(self::PER_PAGE, ['*'], 'dep');

        // Pas de colonne "type" en base : on distingue loyer / droit d'admission /
        // rentrée libre à partir de malade_uuid et mois_concerne, exactement comme
        // le fait l'app elle-même (EntreeFinanciereService), voir MEMOIRE_CONTENU.md
        // (RG19-RG21) pour le détail de cette règle. ->through() applique cette
        // transformation après la pagination, sans casser les infos de page/total.
        // versement_uuid renseigné : rentrée créée par un adidy en argent ; le
        // nom du type se lit par jointure sur le versement (jamais recopié).
        $entreesFinancieres = DB::table('mobile_entree_financiere as e')
            ->leftJoin('mobile_malade as ma', 'ma.uuid', '=', 'e.malade_uuid')
            ->leftJoin('mobile_adidy_versement as av', 'av.uuid', '=', 'e.versement_uuid')
            ->leftJoin('mobile_type_adidy as tad', 'tad.uuid', '=', 'av.type_adidy_uuid')
            ->where('e.id_toby', $idToby)
            ->orderByDesc('e.date')
            ->paginate(self::PER_PAGE, ['e.*', 'ma.nom as malade_nom', 'tad.nom as adidy_type'], 'ef')
            ->through(function ($row) {
                if ($row->versement_uuid !== null) {
                    $row->type_label = 'Adidy — ' . ($row->adidy_type ?? '?');
                } elseif ($row->malade_uuid === null) {
                    $row->type_label = 'Fidirana malalaka';
                } elseif ($row->mois_concerne !== null) {
                    $row->type_label = 'Hofan-trano — ' . $row->mois_concerne;
                } else {
                    $row->type_label = "Vola fidirana";
                }
                return $row;
            });

        $financementConfig = DB::table('mobile_financement_config')
            ->where('id_toby', $idToby)
            ->first();

        $tantara = DB::table('mobile_toby_tantara')
            ->where('id_toby', $idToby)
            ->first();

        $birao = DB::table('mobile_birao')
            ->where('id_toby', $idToby)
            ->orderBy('id')
            ->get();

        $dirigeants = DB::table('mobile_dirigeant_toby')
            ->where('id_toby', $idToby)
            ->orderByDesc('date_debut')
            ->paginate(self::PER_PAGE, ['*'], 'diri');

        return view('toby.toby-mobile', [
            'id' => $id,
            'toby' => $toby,
            'malades' => $malades,
            'presencesMpiandry' => $presencesMpiandry,
            'formations' => $formations,
            'presencesFormation' => $presencesFormation,
            'biensPermanents' => $biensPermanents,
            'biensNonPermanents' => $biensNonPermanents,
            'typesAdidy' => $typesAdidy,
            'versementsAdidy' => $versementsAdidy,
            'depenses' => $depenses,
            'entreesFinancieres' => $entreesFinancieres,
            'financementConfig' => $financementConfig,
            'tantara' => $tantara,
            'birao' => $birao,
            'dirigeants' => $dirigeants,
        ]);
    }

    /** `date_entree`/`date_sortie` de presence_mpiandry sont stockées en UTC
     * naïf ("2026-09-28 08:00:00", sans fuseau dans la colonne elle-même) —
     * voir SyncController::normalizeDate. On précise explicitement 'UTC' à
     * la lecture avant de convertir, plutôt que de laisser Carbon supposer
     * le fuseau par défaut de l'application. Null (sortie pas encore posée)
     * reste null. Format : "28/09/2026 11:00" (heure de Madagascar). */
    public static function toMadagascar(?string $utcDateTime): ?string
    {
        if ($utcDateTime === null) {
            return null;
        }
        return Carbon::parse($utcDateTime, 'UTC')
            ->setTimezone('Indian/Antananarivo')
            ->format('d/m/Y H:i');
    }

    /** Libellé Malagasy d'un poste du Birao — mêmes libellés que l'app (lib/l10n/mg.dart, biraoPoste). */
    public static function biraoPosteLabel(string $poste): string
    {
        return match ($poste) {
            'filoha' => 'Filoha',
            'filoha_mpanampy' => 'Filoha mpanampy',
            'sekreterin_fivoriana' => "Mpitan-tsoratry ny fivoriana",
            'sekreterin_vola' => "Mpitan-tsoratry ny vola",
            'mpitahiry_vola' => 'Mpitahiry vola',
            'mpanolotsaina_1' => 'Mpanolotsaina 1',
            'mpanolotsaina_2' => 'Mpanolotsaina 2',
            default => $poste,
        };
    }

    /** Libellé de la périodicité d'un type d'Adidy — mêmes libellés que l'app (lib/l10n/mg.dart, periodiciteLabel). */
    public static function periodiciteLabel(string $p): string
    {
        return match ($p) {
            'journalier' => "Isan'andro",
            'mensuel' => 'Isam-bolana',
            'annuel' => 'Isan-taona',
            default => $p,
        };
    }
}
