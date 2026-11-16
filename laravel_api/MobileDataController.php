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
 * `index()` ne montre que des compteurs (une carte-lien par section) : les
 * tableaux eux-mêmes vivent sur une page dédiée par section (`detail()`),
 * une par une — constaté en direct le 2026-10-27 que les empiler toutes sur
 * une seule page surchargeait visuellement un écran de téléphone. Birao,
 * Tantara, la config Financement et Sary restent sur la page principale :
 * ni des tableaux, ni assez volumineux pour justifier leur propre page.
 */
class MobileDataController extends Controller
{
    private const PER_PAGE = 25;

    /** Les 7 postes fixes du Birao, dans l'ordre de l'app (voir
     * `_createBiraoTable` / DatabaseHelper côté Flutter) — toujours affichés
     * tous les 7, même quand un poste n'a encore aucune ligne reçue. */
    private const BIRAO_POSTES = [
        'filoha', 'filoha_mpanampy', 'sekreterin_fivoriana', 'sekreterin_vola',
        'mpitahiry_vola', 'mpanolotsaina_1', 'mpanolotsaina_2',
    ];

    /**
     * Une entrée par section "tableau" : la requête (non paginée, liée à
     * `$idToby` au moment de l'appel), les colonnes à afficher (libellé +
     * une fonction qui lit la valeur sur la ligne), et une transformation
     * optionnelle appliquée après pagination (équivalent du `->through()`
     * déjà utilisé avant ce découpage). Une seule définition sert à la fois
     * au comptage (page principale) et à l'affichage complet (page détail).
     */
    private function sections(): array
    {
        return [
            // Juste le nom + un statut en une phrase dans la liste (comme
            // DirigeantsScreen côté app) : le reste (église, contact,
            // Mpitandrina/Mpiandry) vit sur la fiche (voir `rowLink` et
            // `dirigeantDetail()`) — demandé en direct le 2026-10-28.
            'dirigeants' => [
                'icon' => 'fa-user-tie',
                'title' => 'Ray aman-dreny',
                'query' => fn (int $idToby) => DB::table('mobile_dirigeant_toby')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date_debut'),
                'columns' => [
                    ['label' => 'Anarana', 'render' => fn ($r) => $r->anarana],
                    ['label' => '', 'render' => fn ($r) => self::dirigeantStatusLabel($r)],
                ],
                'rowLink' => fn ($r, string $id) => route('toby.mobile.dirigeant', [
                    'id' => $id,
                    'dirigeantUuid' => $r->uuid,
                ]),
            ],

            // Juste le nom dans la liste : le reste (âge, sexe, adresse...)
            // vit sur la fiche du malade (voir `rowLink` et `maladeDetail()`),
            // comme le fait déjà l'app (MaladeDetailScreen) — demandé en
            // direct le 2026-10-27.
            'malades' => [
                'icon' => 'fa-bed-pulse',
                'title' => 'Marary',
                'query' => fn (int $idToby) => DB::table('mobile_malade')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date_entree'),
                'columns' => [
                    ['label' => 'Anarana', 'render' => fn ($r) => $r->nom],
                ],
                'rowLink' => fn ($r, string $id) => route('toby.mobile.malade', [
                    'id' => $id,
                    'maladeUuid' => $r->uuid,
                ]),
            ],

            'presences-mpiandry' => [
                'icon' => 'fa-user-check',
                'title' => "Fahatongavan'ny Mpiandry",
                // date_entree/date_sortie sont les seules colonnes de toute la
                // base à porter une vraie heure (pas juste un jour), stockées
                // par le téléphone en UTC pur : conversion en heure de
                // Madagascar via le `transform` ci-dessous, jamais en lisant
                // la colonne telle quelle.
                'query' => fn (int $idToby) => DB::table('mobile_presence_mpiandry as p')
                    ->join('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'p.id_mpiandry')
                    ->where('p.id_toby', $idToby)
                    ->orderByDesc('p.date_entree')
                    ->select('p.*', 'm.Nom as mpiandry_nom', 'm.Prenom as mpiandry_prenom', 'm.NumCarte as mpiandry_num_carte'),
                'transform' => function ($row) {
                    $row->date_entree_mg = self::toMadagascar($row->date_entree);
                    $row->date_sortie_mg = self::toMadagascar($row->date_sortie);
                    return $row;
                },
                'columns' => [
                    ['label' => 'Mpiandry', 'render' => fn ($r) => trim($r->mpiandry_nom . ' ' . $r->mpiandry_prenom)],
                    ['label' => 'Num. karatra', 'render' => fn ($r) => $r->mpiandry_num_carte],
                    ['label' => 'Niditra', 'render' => fn ($r) => $r->date_entree_mg],
                    ['label' => 'Nivoaka', 'render' => fn ($r) => $r->date_sortie_mg ?? 'Mbola eo'],
                ],
            ],

            // Pas de section "presences-formation" à part : chaque présence
            // répétait le nom de la formation sur sa propre ligne, ce qui
            // n'apportait rien une fois qu'on groupe déjà par formation (voir
            // `rowLink` ci-dessous et `formationPresences()`) — demandé en
            // direct le 2026-10-27.
            'formations' => [
                'icon' => 'fa-chalkboard',
                'title' => 'Fiofanana',
                'query' => fn (int $idToby) => DB::table('mobile_formation')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date_debut'),
                'columns' => [
                    ['label' => 'Lohateny', 'render' => fn ($r) => $r->titre],
                    ['label' => 'Nanomboka', 'render' => fn ($r) => $r->date_debut],
                    ['label' => 'Niafara', 'render' => fn ($r) => $r->date_fin],
                ],
                // Chaque formation mène à la liste de ses présents (voir
                // `formationPresences()`), plutôt qu'une section globale à
                // part qui répétait le titre de la formation sur chaque ligne.
                'rowLink' => fn ($r, string $id) => route('toby.mobile.formation.presences', [
                    'id' => $id,
                    'formationUuid' => $r->uuid,
                ]),
            ],

            'biens-permanents' => [
                'icon' => 'fa-box',
                'title' => 'Fananana maharitra',
                'query' => fn (int $idToby) => DB::table('mobile_bien_permanent')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date_acquisition'),
                'columns' => [
                    ['label' => 'Anarana', 'render' => fn ($r) => $r->nom],
                    ['label' => 'Famaritana', 'render' => fn ($r) => $r->description ?? '—'],
                    ['label' => 'Nahazoana azy', 'render' => fn ($r) => $r->date_acquisition ?? '—'],
                ],
            ],

            'biens-non-permanents' => [
                'icon' => 'fa-gift',
                'title' => 'Fanomezana',
                'query' => fn (int $idToby) => DB::table('mobile_bien_non_permanent')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date_entree'),
                'columns' => [
                    ['label' => 'Anarana', 'render' => fn ($r) => $r->nom],
                    ['label' => 'Mpanome', 'render' => fn ($r) => $r->nom_donateur ?? '—'],
                    ['label' => 'Niditra', 'render' => fn ($r) => $r->date_entree],
                    ['label' => 'Nalaina', 'render' => fn ($r) => $r->date_sortie ?? 'Tsy mbola nalaina'],
                ],
            ],

            // Nom + résumé périodicité/cible dans la liste (comme
            // AdidyTypesScreen côté app) : le flag "argent" (RG25) et le
            // statut actif/inactif, invisibles sur le web jusqu'ici, vivent
            // sur la fiche (voir `rowLink` et `typeAdidyDetail()`) — demandé
            // en direct le 2026-10-28.
            'types-adidy' => [
                'icon' => 'fa-hand-holding-heart',
                'title' => 'Karazana Adidy',
                'query' => fn (int $idToby) => DB::table('mobile_type_adidy')
                    ->where('id_toby', $idToby)
                    ->orderBy('nom'),
                'columns' => [
                    ['label' => 'Anarana', 'render' => fn ($r) => $r->nom],
                    ['label' => "Ho an'ny", 'render' => fn ($r) => $r->pour === 'mpiandry' ? 'Mpiandry' : 'Fiangonana'],
                    ['label' => '', 'render' => fn ($r) => self::adidyTypeCibleLabel($r)],
                ],
                'rowLink' => fn ($r, string $id) => route('toby.mobile.type-adidy', [
                    'id' => $id,
                    'typeUuid' => $r->uuid,
                ]),
            ],

            'versements-adidy' => [
                'icon' => 'fa-coins',
                'title' => 'Fandoavana Adidy',
                'query' => fn (int $idToby) => DB::table('mobile_adidy_versement as v')
                    ->join('mobile_type_adidy as t', 't.uuid', '=', 'v.type_adidy_uuid')
                    ->leftJoin('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'v.id_mpiandry')
                    ->leftJoin('s_fiangonana as fi', 'fi.IDS_Fiangonana', '=', 'v.id_fiangonana')
                    ->where('v.id_toby', $idToby)
                    ->orderByDesc('v.date')
                    ->select('v.*', 't.nom as type_nom', 't.unite as type_unite', 'm.Nom as mpiandry_nom', 'm.Prenom as mpiandry_prenom', 'fi.Nom_Fiangonana as fiangonana_nom'),
                'columns' => [
                    ['label' => 'Karazana', 'render' => fn ($r) => $r->type_nom],
                    ['label' => 'Mpandoa', 'render' => fn ($r) => $r->mpiandry_nom ? trim($r->mpiandry_nom . ' ' . $r->mpiandry_prenom) : $r->fiangonana_nom],
                    ['label' => 'Vola / isa', 'render' => fn ($r) => number_format((float) $r->montant, 0, ',', ' ') . ' ' . $r->type_unite],
                    ['label' => 'Daty', 'render' => fn ($r) => $r->date],
                    ['label' => "Volana voakasik'io", 'render' => fn ($r) => $r->mois_concerne ?? '—'],
                ],
            ],

            'depenses' => [
                'icon' => 'fa-money-bill-wave',
                'title' => 'Vola nivoaka',
                'query' => fn (int $idToby) => DB::table('mobile_depense')
                    ->where('id_toby', $idToby)
                    ->orderByDesc('date'),
                'columns' => [
                    ['label' => "Anton'ny", 'render' => fn ($r) => $r->motif ?? '—'],
                    ['label' => 'Vola', 'render' => fn ($r) => number_format((float) $r->montant, 0, ',', ' ')],
                    ['label' => 'Daty', 'render' => fn ($r) => $r->date],
                ],
            ],

            'entrees-financieres' => [
                'icon' => 'fa-money-bill-trend-up',
                'title' => 'Vola niditra',
                // `qui` (colonne "Mifandray amin'ny") : une seule colonne
                // pour les trois origines possibles d'une rentrée — un
                // malade (loyer/droit d'admission), un payeur d'Adidy en
                // argent (Mpiandry ou Fiangonana, lu par jointure sur le
                // versement, jamais recopié — même logique que
                // EntreeFinanciereService.listFidirana côté Flutter), ou un
                // nom libre (rentrée libre). Avant ce correctif, "Marary
                // mifandray" et "Iza" étaient deux colonnes séparées,
                // toujours à moitié vides puisqu'une rentrée n'est jamais
                // des deux à la fois (constaté en direct le 2026-10-27) ; et
                // la jointure Mpiandry/Fiangonana manquait complètement, donc
                // "Iza" restait "—" même pour un Adidy dont le payeur est
                // connu.
                'query' => fn (int $idToby) => DB::table('mobile_entree_financiere as e')
                    ->leftJoin('mobile_malade as ma', 'ma.uuid', '=', 'e.malade_uuid')
                    ->leftJoin('mobile_adidy_versement as av', 'av.uuid', '=', 'e.versement_uuid')
                    ->leftJoin('mobile_type_adidy as tad', 'tad.uuid', '=', 'av.type_adidy_uuid')
                    ->leftJoin('s_mpiandry as emp', 'emp.IDS_Mpiandry', '=', 'av.id_mpiandry')
                    ->leftJoin('s_fiangonana as efi', 'efi.IDS_Fiangonana', '=', 'av.id_fiangonana')
                    ->where('e.id_toby', $idToby)
                    ->orderByDesc('e.date')
                    ->select(
                        'e.*',
                        'ma.nom as malade_nom',
                        'tad.nom as adidy_type',
                        'emp.Nom as adidy_mpiandry_nom',
                        'emp.Prenom as adidy_mpiandry_prenom',
                        'efi.Nom_Fiangonana as adidy_fiangonana_nom',
                    ),
                // Pas de colonne "type" en base : on distingue loyer / droit
                // d'admission / rentrée libre / Adidy à partir de
                // malade_uuid, mois_concerne et versement_uuid, exactement
                // comme le fait l'app elle-même (EntreeFinanciereService),
                // voir MEMOIRE_CONTENU.md (RG19-RG21, RG25) pour le détail.
                // `malade_nom` peut rester `null` même quand `malade_uuid`
                // est renseigné : la ligne pointe alors vers un malade qui
                // n'existe plus côté serveur (jamais synchronisé, ou données
                // de test orphelines après réinitialisation de la base
                // locale) — affiché "—", pas une erreur de la jointure.
                'transform' => function ($row) {
                    if ($row->versement_uuid !== null) {
                        $row->type_label = 'Adidy — ' . ($row->adidy_type ?? '?');
                        $row->qui = $row->adidy_mpiandry_nom !== null
                            ? trim($row->adidy_mpiandry_nom . ' ' . $row->adidy_mpiandry_prenom)
                            : $row->adidy_fiangonana_nom;
                    } elseif ($row->malade_uuid === null) {
                        $row->type_label = 'Fidirana malalaka';
                        $row->qui = $row->nom;
                    } elseif ($row->mois_concerne !== null) {
                        $row->type_label = 'Hofan-trano — ' . $row->mois_concerne;
                        $row->qui = $row->malade_nom;
                    } else {
                        $row->type_label = 'Vola fidirana';
                        $row->qui = $row->malade_nom;
                    }
                    return $row;
                },
                'columns' => [
                    ['label' => 'Karazana', 'render' => fn ($r) => $r->type_label],
                    ['label' => "Mifandray amin'ny", 'render' => fn ($r) => $r->qui ?? '—'],
                    ['label' => "Anton'ny", 'render' => fn ($r) => $r->motif ?? '—'],
                    ['label' => 'Vola', 'render' => fn ($r) => number_format((float) $r->montant, 0, ',', ' ')],
                    ['label' => 'Daty', 'render' => fn ($r) => $r->date],
                ],
            ],
        ];
    }

    public function index(string $id): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;
        $sections = $this->sections();

        $counts = [];
        foreach ($sections as $slug => $def) {
            $counts[$slug] = $def['query']($idToby)->count();
        }

        $financementConfig = DB::table('mobile_financement_config')
            ->where('id_toby', $idToby)
            ->first();

        $tantara = DB::table('mobile_toby_tantara')
            ->where('id_toby', $idToby)
            ->first();

        // Toujours les 7 postes, dans l'ordre fixe (BIRAO_POSTES), même ceux
        // sans ligne reçue — comme BiraoScreen côté app (qui montre toujours
        // les 7, "Mbola tsy voafenoina." pour un poste encore vide).
        $biraoRows = DB::table('mobile_birao')
            ->where('id_toby', $idToby)
            ->get()
            ->keyBy('poste');
        $birao = collect(self::BIRAO_POSTES)
            ->map(fn ($poste) => ['poste' => $poste, 'row' => $biraoRows->get($poste)])
            ->all();

        // Photos : envoyées par le téléphone (SyncController::uploadPhoto) ou
        // ajoutées ici même depuis le site (TobyPhotoController) — les deux
        // écrivent dans la même table, le téléphone ne retélécharge jamais ce
        // qui est fait côté site. Jamais beaucoup de lignes : pas de pagination.
        $photos = DB::table('mobile_toby_photo')
            ->where('id_toby', $idToby)
            ->orderByDesc('created_at')
            ->get();

        return view('toby.toby-mobile', [
            'id' => $id,
            'toby' => $toby,
            'sections' => $sections,
            'counts' => $counts,
            'financementConfig' => $financementConfig,
            'tantara' => $tantara,
            'birao' => $birao,
            'photos' => $photos,
        ]);
    }

    /**
     * Page dédiée à une seule section tabulaire (voir `sections()`) —
     * remplace l'ancien affichage où tous les tableaux étaient empilés sur
     * la page principale (surchargeait visuellement un écran de téléphone,
     * constaté en direct le 2026-10-27).
     */
    public function detail(string $id, string $section): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        // Cas particulier : affichée groupée par séjour, pas en liste plate
        // de colonnes — voir presencesMpiandryGrouped().
        if ($section === 'presences-mpiandry') {
            return $this->presencesMpiandryGrouped($id, $toby);
        }

        // Cas particulier : regroupée par payeur, pas une ligne par versement
        // — voir versementsAdidyGrouped().
        if ($section === 'versements-adidy') {
            return $this->versementsAdidyGrouped($id, $toby);
        }

        $def = $this->sections()[$section] ?? null;
        if ($def === null) {
            abort(404);
        }

        $rows = $def['query']($idToby)->paginate(self::PER_PAGE);
        if (isset($def['transform'])) {
            $rows = $rows->through($def['transform']);
        }
        if (isset($def['rowLink'])) {
            $rows = $rows->through(function ($row) use ($def, $id) {
                $row->_link = ($def['rowLink'])($row, $id);
                return $row;
            });
        }

        return view('toby.toby-mobile-detail', [
            'id' => $id,
            'toby' => $toby,
            'title' => $def['title'],
            'icon' => $def['icon'],
            'columns' => $def['columns'],
            'rows' => $rows,
            'backUrl' => route('toby.mobile', ['id' => $id]),
        ]);
    }

    /**
     * Les séjours (voir `presenceGroupsFor()`) groupés par (jour d'arrivée,
     * jour de départ), même jour d'arrivée et de départ, heure de
     * Madagascar — exactement ce que fait déjà l'app
     * (PresenceService.groupStays/historyGroups,
     * lib/screens/presents_screen.dart) — demandé en direct le 2026-10-27
     * pour afficher pareil des deux côtés.
     *
     * Résumé seulement (date + nombre de mpiandry) ici, pas la liste des
     * membres : demandé en direct le 2026-10-28, même logique côté app
     * (PresentsScreen/_GroupCard, voir lib/screens/presence_group_detail_screen.dart)
     * pour ne pas tout déplier d'entrée. Clic → `presencesMpiandryGroupDetail()`.
     */
    private function presencesMpiandryGrouped(string $id, Toby $toby): View
    {
        $list = $this->presenceGroupsFor($toby->IDS_Toby);
        foreach ($list as &$g) {
            $g['link'] = route('toby.mobile.presences.group', [
                'id' => $id,
                'entryDay' => $g['entryDay'],
                'exitDay' => $g['exitDay'] ?? 'mbola-eto',
            ]);
        }
        unset($g);

        return view('toby.toby-mobile-presences', [
            'id' => $id,
            'toby' => $toby,
            'groups' => $list,
            'backUrl' => route('toby.mobile', ['id' => $id]),
        ]);
    }

    /**
     * Les membres d'un seul séjour (voir `presenceGroupsFor()`) — demandé en
     * direct le 2026-10-28, même principe que `formationPresences()` :
     * recalcule les mêmes groupes et n'en garde qu'un, plutôt qu'un identifiant
     * de groupe stocké (un groupe n'existe qu'en mémoire, recalculé à chaque
     * requête — voir `mobile_presence_mpiandry`, aucune colonne de groupe).
     */
    public function presencesMpiandryGroupDetail(string $id, string $entryDay, string $exitDay): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $key = $entryDay . '|' . ($exitDay === 'mbola-eto' ? '' : $exitDay);

        $groups = $this->presenceGroupsFor($toby->IDS_Toby);
        $group = $groups[$key] ?? null;
        if ($group === null) {
            abort(404);
        }

        return view('toby.toby-mobile-presences-group', [
            'id' => $id,
            'toby' => $toby,
            'group' => $group,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'presences-mpiandry']),
        ]);
    }

    /**
     * Construit les groupes de séjour (clé "entryDay|exitDay", exitDay vide
     * si en cours) pour un Toby — partagé par `presencesMpiandryGrouped()`
     * (résumés) et `presencesMpiandryGroupDetail()` (un seul groupe, en
     * détail). Voir `PresenceService.groupStays` côté app pour la même
     * logique.
     */
    private function presenceGroupsFor(int $idToby): array
    {
        $stays = DB::table('mobile_presence_mpiandry as p')
            ->join('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'p.id_mpiandry')
            ->where('p.id_toby', $idToby)
            ->orderByDesc('p.date_entree')
            ->select('p.date_entree', 'p.date_sortie', 'p.id_mpiandry', 'm.Nom as nom', 'm.Prenom as prenom', 'm.NumCarte as num_carte')
            ->get();

        $groups = [];
        foreach ($stays as $s) {
            $entreeMg = Carbon::parse($s->date_entree, 'UTC')->setTimezone('Indian/Antananarivo');
            $sortieMg = $s->date_sortie !== null
                ? Carbon::parse($s->date_sortie, 'UTC')->setTimezone('Indian/Antananarivo')
                : null;
            $entryDay = $entreeMg->format('Y-m-d');
            $exitDay = $sortieMg?->format('Y-m-d');

            $key = $entryDay . '|' . ($exitDay ?? '');
            if (!isset($groups[$key])) {
                $groups[$key] = ['entryDay' => $entryDay, 'exitDay' => $exitDay, 'members' => []];
            }
            $groups[$key]['members'][] = (object) [
                'fullName' => trim(($s->nom ?? '') . ' ' . ($s->prenom ?? '')),
                // Lien vers la fiche Mpiandry du site (mpiandry.show), même
                // convention d'id en base64 que partout ailleurs — demandé
                // en direct le 2026-10-28, un système de présence déjà
                // présent sur le site fait déjà ça.
                'link' => route('mpiandry.show', ['id' => base64_encode($s->id_mpiandry)]),
                'entreeTime' => $entreeMg->format('H:i'),
                'detail' => 'Karatra ' . $s->num_carte . ' · ' . $entreeMg->format('H:i')
                    . ' → ' . ($sortieMg !== null ? $sortieMg->format('H:i') : 'Mbola eto'),
            ];
        }

        // Dans chaque groupe, mêmes membres mais dans l'ordre d'arrivée puis
        // par nom — comme PresenceService.groupStays côté app.
        foreach ($groups as &$g) {
            usort($g['members'], function ($a, $b) {
                $c = $a->entreeTime <=> $b->entreeTime;
                return $c !== 0 ? $c : strcmp($a->fullName, $b->fullName);
            });
            $g['ongoing'] = $g['exitDay'] === null;
            $from = Carbon::createFromFormat('Y-m-d', $g['entryDay'])->format('d/m/Y');
            if ($g['exitDay'] === null) {
                $g['title'] = "$from → Mbola eto";
            } elseif ($g['exitDay'] === $g['entryDay']) {
                $g['title'] = $from;
            } else {
                $g['title'] = $from . ' → ' . Carbon::createFromFormat('Y-m-d', $g['exitDay'])->format('d/m/Y');
            }
        }
        unset($g);

        // Même ordre que l'app : jour d'arrivée le plus récent d'abord, les
        // séjours en cours passent avant ceux déjà terminés pour un même
        // jour d'arrivée, puis par jour de départ décroissant. uasort garde
        // les clés ("entryDay|exitDay"), nécessaires pour que
        // presencesMpiandryGroupDetail() retrouve un groupe par sa clé.
        uasort($groups, function ($a, $b) {
            $c = $b['entryDay'] <=> $a['entryDay'];
            if ($c !== 0) return $c;
            if ($a['ongoing'] !== $b['ongoing']) return $a['ongoing'] ? -1 : 1;
            return ($b['exitDay'] ?? '') <=> ($a['exitDay'] ?? '');
        });

        return $groups;
    }

    /**
     * Fandoavana Adidy regroupée par payeur (Mpiandry ou Fiangonana), pas
     * une ligne par versement : demandé en direct le 2026-10-28, beaucoup de
     * monde va payer au fil du temps et une ligne par paiement grossirait
     * sans fin. Contrairement à `presencesMpiandryGrouped()`, ce n'est pas
     * un simple décalque de l'app — l'app ne montre jamais qu'une barre de
     * progression de l'année en cours par personne (AdidyProgressBody),
     * jamais l'historique complet des années passées. Cette page web sert
     * justement à consulter tout cet historique, donc on garde tous les
     * versements de toutes les années, juste groupés par payeur plutôt
     * qu'en vrac. Pas de total en Ariary dans le résumé : un même payeur
     * peut verser sur plusieurs types d'unités différentes (Ar, kg...),
     * les additionner n'aurait pas de sens.
     */
    private function versementsAdidyGrouped(string $id, Toby $toby): View
    {
        $idToby = $toby->IDS_Toby;
        $rows = DB::table('mobile_adidy_versement as v')
            ->leftJoin('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'v.id_mpiandry')
            ->leftJoin('s_fiangonana as fi', 'fi.IDS_Fiangonana', '=', 'v.id_fiangonana')
            ->where('v.id_toby', $idToby)
            ->select(
                'v.id_mpiandry',
                'v.id_fiangonana',
                'm.Nom as mpiandry_nom',
                'm.Prenom as mpiandry_prenom',
                'fi.Nom_Fiangonana as fiangonana_nom',
            )
            ->get();

        $payers = [];
        foreach ($rows as $r) {
            if ($r->id_mpiandry !== null) {
                $key = 'mpiandry:' . $r->id_mpiandry;
                $nom = trim(($r->mpiandry_nom ?? '') . ' ' . ($r->mpiandry_prenom ?? ''));
                $type = 'mpiandry';
                $payerId = $r->id_mpiandry;
            } else {
                $key = 'fiangonana:' . $r->id_fiangonana;
                $nom = $r->fiangonana_nom ?? '?';
                $type = 'fiangonana';
                $payerId = $r->id_fiangonana;
            }
            if (!isset($payers[$key])) {
                $payers[$key] = ['nom' => $nom, 'type' => $type, 'payerId' => $payerId, 'count' => 0];
            }
            $payers[$key]['count']++;
        }

        $list = array_values($payers);
        usort($list, fn ($a, $b) => strcmp($a['nom'], $b['nom']));

        return view('toby.toby-mobile-versements-payers', [
            'id' => $id,
            'toby' => $toby,
            'payers' => $list,
            'backUrl' => route('toby.mobile', ['id' => $id]),
        ]);
    }

    /**
     * Les versements d'un payeur précis (voir `versementsAdidyGrouped()`) —
     * réutilise le gabarit générique `toby-mobile-detail` (colonnes), comme
     * `formationPresences()` pour les présents d'une formation.
     */
    public function versementsAdidyForPayer(string $id, string $type, int $payerId): View
    {
        if (!in_array($type, ['mpiandry', 'fiangonana'], true)) {
            abort(404);
        }
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        if ($type === 'mpiandry') {
            $payeur = DB::table('s_mpiandry')->where('IDS_Mpiandry', $payerId)->first();
            $nom = $payeur !== null ? trim($payeur->Nom . ' ' . $payeur->Prenom) : '?';
        } else {
            $payeur = DB::table('s_fiangonana')->where('IDS_Fiangonana', $payerId)->first();
            $nom = $payeur->Nom_Fiangonana ?? $payeur->Nom ?? '?';
        }

        $column = $type === 'mpiandry' ? 'id_mpiandry' : 'id_fiangonana';
        $rows = DB::table('mobile_adidy_versement as v')
            ->join('mobile_type_adidy as t', 't.uuid', '=', 'v.type_adidy_uuid')
            ->where('v.id_toby', $idToby)
            ->where("v.$column", $payerId)
            ->orderByDesc('v.date')
            ->select('v.*', 't.nom as type_nom', 't.unite as type_unite')
            ->paginate(self::PER_PAGE);

        return view('toby.toby-mobile-detail', [
            'id' => $id,
            'toby' => $toby,
            'title' => $nom,
            'icon' => 'fa-coins',
            'columns' => [
                ['label' => 'Karazana', 'render' => fn ($r) => $r->type_nom],
                ['label' => 'Vola / isa', 'render' => fn ($r) => number_format((float) $r->montant, 0, ',', ' ') . ' ' . $r->type_unite],
                ['label' => 'Daty', 'render' => fn ($r) => $r->date],
                ["label" => "Volana voakasik'io", 'render' => fn ($r) => $r->mois_concerne ?? '—'],
            ],
            'rows' => $rows,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'versements-adidy']),
        ]);
    }

    /**
     * Fiche d'un malade — toutes ses infos, pas juste les quelques colonnes
     * de la liste (voir le `rowLink` de la section `malades`), exactement
     * comme le fait déjà l'app (MaladeDetailScreen) : demandé en direct le
     * 2026-10-27. Lecture seule, pas d'enregistrement de sortie ici (cette
     * page web est de la consultation, voir la remarque en tête de fichier).
     */
    public function maladeDetail(string $id, string $maladeUuid): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $malade = DB::table('mobile_malade')
            ->where('id_toby', $idToby)
            ->where('uuid', $maladeUuid)
            ->first();
        if ($malade === null) {
            abort(404);
        }

        return view('toby.toby-mobile-malade', [
            'id' => $id,
            'toby' => $toby,
            'malade' => $malade,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'malades']),
        ]);
    }

    /** Le même statut en une phrase que DirigeantsScreen côté app (sans le
     * badge, purement textuel ici) : "Nanomboka ny {date}" en cours, sinon
     * "{début} - {fin}". */
    public static function dirigeantStatusLabel(object $r): string
    {
        $debut = Carbon::parse($r->date_debut)->format('d/m/Y');
        if ($r->date_fin === null) {
            return 'Nanomboka ny ' . $debut;
        }
        return $debut . ' - ' . Carbon::parse($r->date_fin)->format('d/m/Y');
    }

    /**
     * Fiche d'un dirigeant — toutes ses infos, comme DirigeantDetailScreen
     * côté app (sans le bouton "clôturer le mandat" : page de consultation).
     * Demandé en direct le 2026-10-28, même logique que `maladeDetail()`.
     */
    public function dirigeantDetail(string $id, string $dirigeantUuid): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $dirigeant = DB::table('mobile_dirigeant_toby')
            ->where('id_toby', $idToby)
            ->where('uuid', $dirigeantUuid)
            ->first();
        if ($dirigeant === null) {
            abort(404);
        }

        return view('toby.toby-mobile-dirigeant', [
            'id' => $id,
            'toby' => $toby,
            'dirigeant' => $dirigeant,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'dirigeants']),
        ]);
    }

    /**
     * Tantara — toutes ses infos, comme TantaraScreen côté app. Demandé en
     * direct le 2026-10-28 : la page principale ne montre plus qu'un lien,
     * tout afficher d'entrée surchargeait la page principale.
     */
    public function tantaraDetail(string $id): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $tantara = DB::table('mobile_toby_tantara')
            ->where('id_toby', $idToby)
            ->first();

        return view('toby.toby-mobile-tantara', [
            'id' => $id,
            'toby' => $toby,
            'tantara' => $tantara,
            'backUrl' => route('toby.mobile', ['id' => $id]),
        ]);
    }

    /**
     * Fiche d'un membre du Birao — un des 7 postes fixes (voir
     * BIRAO_POSTES), jamais créé/supprimé, juste rempli ou non. Demandé en
     * direct le 2026-10-28 : la page principale ne montre plus que
     * poste + nom du titulaire (voir `index()`), le reste vit ici — comme
     * BiraoScreen/BiraoFormScreen côté app (en lecture seule : pas de
     * formulaire de modification sur cette page web de consultation).
     */
    public function biraoDetail(string $id, string $poste): View
    {
        if (!in_array($poste, self::BIRAO_POSTES, true)) {
            abort(404);
        }
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $membre = DB::table('mobile_birao')
            ->where('id_toby', $idToby)
            ->where('poste', $poste)
            ->first();

        return view('toby.toby-mobile-birao', [
            'id' => $id,
            'toby' => $toby,
            'poste' => $poste,
            'membre' => $membre,
            'backUrl' => route('toby.mobile', ['id' => $id]),
        ]);
    }

    /** Valeur enregistrée (`Homme`…) → texte affiché, inconnu → tel quel —
     * même mapping que l'app (lib/l10n/mg.dart, Mg.storedValue), pour que la
     * fiche web d'un malade affiche exactement ce que montre l'app. */
    public static function storedValueLabel(?string $stored): string
    {
        return match ($stored) {
            'Homme' => 'Lahy',
            'Femme' => 'Vavy',
            'Célibataire' => 'Tsy manambady',
            'Marié(e)' => 'Manambady',
            'Divorcé(e)' => 'Nisaraka',
            'Veuf(ve)' => 'Maty vady',
            default => $stored ?? '',
        };
    }

    /**
     * Les présents à une formation précise (voir le `rowLink` de la section
     * `formations`) : évite de répéter le nom de la formation sur chaque
     * ligne d'une section globale, en regroupant plutôt les présents sous la
     * formation elle-même. Même vue `toby-mobile-detail` que les autres
     * sections, construite directement ici plutôt que via `sections()`
     * puisqu'elle dépend d'un paramètre (`$formationUuid`) en plus de l'id
     * du Toby.
     */
    public function formationPresences(string $id, string $formationUuid): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $formation = DB::table('mobile_formation')
            ->where('id_toby', $idToby)
            ->where('uuid', $formationUuid)
            ->first();
        if ($formation === null) {
            abort(404);
        }

        $rows = DB::table('mobile_presence_formation as p')
            ->join('s_mpiandry as m', 'm.IDS_Mpiandry', '=', 'p.id_mpiandry')
            ->where('p.id_toby', $idToby)
            ->where('p.formation_uuid', $formationUuid)
            ->orderByDesc('p.date')
            ->select('p.*', 'm.Nom as mpiandry_nom', 'm.Prenom as mpiandry_prenom')
            ->paginate(self::PER_PAGE);

        return view('toby.toby-mobile-detail', [
            'id' => $id,
            'toby' => $toby,
            'title' => "Fahatongavana — {$formation->titre}",
            'icon' => 'fa-clipboard-check',
            'columns' => [
                // `raw` : lien vers la fiche Mpiandry du site (mpiandry.show,
                // même convention d'id en base64 que partout ailleurs sur ce
                // site — confirmé via MpiandryController::show()). Demandé
                // en direct le 2026-10-28 : un système de présence déjà
                // présent sur le site fait déjà ça, donc on le réutilise au
                // lieu d'un simple texte. Construit ici (en PHP, pas en
                // Blade) : un composant Blade (<x-secondary-button>) ne
                // s'invoque pas depuis du PHP brut, donc on reproduit
                // exactement ses classes (vues dans
                // resources/views/components/secondary-button.blade.php,
                // déjà compilées puisque ce fichier est lui-même scanné par
                // Tailwind) plutôt qu'un simple lien texte bleu — demandé en
                // direct le 2026-10-28.
                ['label' => 'Mpiandry', 'raw' => true, 'render' => fn ($r) =>
                    '<a href="' . e(route('mpiandry.show', ['id' => base64_encode($r->id_mpiandry)])) . '" style="text-decoration:none;">'
                    . '<button type="button" class="inline-flex items-center px-4 py-2 bg-white border border-gray-300 rounded-md font-semibold text-xs text-gray-700 uppercase tracking-widest shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-25 transition ease-in-out duration-150">'
                    . e(trim($r->mpiandry_nom . ' ' . $r->mpiandry_prenom)) . '</button></a>'],
                ['label' => 'Daty', 'render' => fn ($r) => $r->date],
            ],
            'rows' => $rows,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'formations']),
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

    /** Résumé périodicité + cible d'un type d'Adidy en une phrase — même
     * format que la liste côté app (AdidyTypesScreen._TypeList). */
    public static function adidyTypeCibleLabel(object $r): string
    {
        $periodicite = self::periodiciteLabel($r->periodicite);
        $label = $r->cible_repetee ? 'Tanjona isam-bolana' : 'Tanjona isan-taona';
        $cible = number_format((float) $r->cible, 0, ',', ' ') . ($r->unite !== null ? ' ' . $r->unite : '');
        return "$periodicite · $label $cible";
    }

    /**
     * Fiche d'un type d'Adidy — toutes ses infos, comme
     * AdidyTypeDetailScreen côté app (sans les boutons "modifier"/"esory" :
     * page de consultation), y compris le flag "Vola (Ariary)" (RG25)
     * resté invisible sur le web jusqu'ici. Demandé en direct le 2026-10-28,
     * même logique que `maladeDetail()`/`dirigeantDetail()`.
     */
    public function typeAdidyDetail(string $id, string $typeUuid): View
    {
        $toby = Toby::findOrFail(base64_decode($id));
        $idToby = $toby->IDS_Toby;

        $type = DB::table('mobile_type_adidy')
            ->where('id_toby', $idToby)
            ->where('uuid', $typeUuid)
            ->first();
        if ($type === null) {
            abort(404);
        }

        return view('toby.toby-mobile-type-adidy', [
            'id' => $id,
            'toby' => $toby,
            'type' => $type,
            'backUrl' => route('toby.mobile.detail', ['id' => $id, 'section' => 'types-adidy']),
        ]);
    }

    /**
     * Sert une photo du Toby (voir `toby_photos` dans `toby-mobile.blade.php`).
     * Jamais un fichier statique : les photos vivent dans `storage/app/`, pas
     * `public/`, justement pour ne pas dépendre de l'organisation réelle du
     * document racine sur cet hébergement (inconnue, inaccessible sans shell)
     * — voir `TobyPhotoController`/`SyncController::uploadPhoto`. `$idToby`
     * et `$filename` sont déjà contraints par la route (voir `routes/web.php`)
     * à des caractères sûrs, mais on revérifie quand même ici qu'elle
     * correspond bien à une ligne existante, pour ne jamais lire un chemin
     * construit à la main par un visiteur.
     */
    public function photo(int $idToby, string $filename)
    {
        $exists = DB::table('mobile_toby_photo')
            ->where('id_toby', $idToby)
            ->where('chemin', $filename)
            ->exists();
        if (!$exists) {
            abort(404);
        }

        $path = storage_path("app/toby-photos/$idToby/$filename");
        if (!is_file($path)) {
            abort(404);
        }

        return response()->file($path);
    }
}
