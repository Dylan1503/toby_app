import '../database/database_helper.dart';
import '../utils/dates.dart';
import 'financement_config_service.dart';
import 'malade_service.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Progression du loyer (Hofan-trano) d'un malade : payé mois par mois sur
/// la durée du séjour — pas l'année civile, comme pour l'Adidy — jusqu'à sa
/// sortie (ou aujourd'hui s'il est encore présent).
class LoyerProgress {
  const LoyerProgress({
    required this.montantMensuel,
    required this.parMois,
    required this.moisAttendus,
  });

  final double montantMensuel;

  /// Total payé par mois concerné (clé `"YYYY-MM"`), pas par date de paiement.
  final Map<String, double> parMois;

  /// Tous les mois du séjour, dans l'ordre.
  final List<String> moisAttendus;

  /// Nombre de mois du séjour où le montant mensuel attendu est atteint.
  int get monthsDone =>
      parMois.values.where((v) => v >= montantMensuel).length;

  bool get atteint => moisAttendus.isNotEmpty && monthsDone >= moisAttendus.length;
}

/// Progression du droit d'admission (Saram-pidirana) d'un malade : payé une
/// fois, pas de notion de mois.
class DroitProgress {
  const DroitProgress({required this.montantAttendu, required this.total});

  final double montantAttendu;
  final double total;

  bool get atteint => total >= montantAttendu;
}

/// Ce qu'un malade doit à ce Toby, selon ce que ce Toby fait payer :
/// [loyer] et [droit] sont `null` quand ce Toby n'a pas configuré ce
/// montant (voir `FinancementConfigService`), pas quand le malade n'a rien
/// payé — un malade qui n'a encore rien versé a quand même un `loyer` non
/// nul, juste à 0 payé.
class MaladeFinancementInfo {
  const MaladeFinancementInfo({this.loyer, this.droit});

  final LoyerProgress? loyer;
  final DroitProgress? droit;
}

/// Rentrées d'argent : loyer et droit d'admission liés à un malade, et
/// rentrées libres (dons, cotisations) qui ne le sont pas.
class EntreeFinanciereService {
  EntreeFinanciereService(
    this.db, {
    FinancementConfigService? config,
    DateTime Function()? clock,
  })  : config = config ?? FinancementConfigService(db),
        _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final FinancementConfigService config;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// Le loyer (si configuré) et le droit d'admission (si configuré) de
  /// [malade]. Les deux sont `null` si ce Toby n'en fait payer aucun.
  Future<MaladeFinancementInfo> progressForMalade(Malade malade) async {
    final c = await config.get();
    final database = await db.database;

    LoyerProgress? loyer;
    final montantLoyer = c?.montantLoyerMensuel;
    if (montantLoyer != null) {
      final rows = await database.query(
        'entree_financiere',
        where: 'id_malade = ? AND mois_concerne IS NOT NULL',
        whereArgs: [malade.id],
      );
      final parMois = <String, double>{};
      for (final r in rows) {
        final mc = r['mois_concerne'] as String;
        final amount = (r['montant'] as num).toDouble();
        parMois[mc] = (parMois[mc] ?? 0) + amount;
      }
      loyer = LoyerProgress(
        montantMensuel: montantLoyer,
        parMois: parMois,
        moisAttendus: monthsBetween(malade.dateEntree, malade.dateSortie ?? today()),
      );
    }

    DroitProgress? droit;
    final montantDroit = c?.montantDroitAdmission;
    if (montantDroit != null) {
      final rows = await database.query(
        'entree_financiere',
        where: 'id_malade = ? AND mois_concerne IS NULL',
        whereArgs: [malade.id],
      );
      final total =
          rows.fold<double>(0, (sum, r) => sum + (r['montant'] as num).toDouble());
      droit = DroitProgress(montantAttendu: montantDroit, total: total);
    }

    return MaladeFinancementInfo(loyer: loyer, droit: droit);
  }

  /// Enregistre un versement de loyer pour [moisConcerne] (`"YYYY-MM"`),
  /// toujours obligatoire. Reste possible après la sortie, pour régulariser
  /// un mois resté impayé pendant le séjour : seule la contrainte que
  /// [moisConcerne] tombe dans le séjour s'applique.
  Future<void> recordLoyer({
    required Malade malade,
    required double montant,
    required String moisConcerne,
    DateTime? date,
  }) async {
    if (montant <= 0) throw const ScanException(Mg.financementMontantInvalid);
    final d = dayString(date ?? _clock());
    if (d.compareTo(today()) > 0) throw const ScanException(Mg.adidyDateFuture);
    final bounds = monthsBetween(malade.dateEntree, malade.dateSortie ?? today());
    if (!bounds.contains(moisConcerne)) {
      throw const ScanException(Mg.entreeMonthOutOfRange);
    }
    // Pas une égalité stricte : un versement partiel (moins que le loyer
    // mensuel) est un cas normal (paiement en plusieurs fois, voir
    // LoyerProgress.monthsDone). Seul un montant anormalement élevé (plus du
    // double du loyer configuré) est refusé, pour attraper une faute de
    // frappe (ex. 400000 tapé au lieu de 40000) sans bloquer un vrai
    // dépassement raisonnable (pourboire, avance...).
    final montantMensuel = (await config.get())?.montantLoyerMensuel;
    if (montantMensuel != null && montant > montantMensuel * 2) {
      throw ScanException(Mg.loyerMontantTropEleve(montantMensuel.toStringAsFixed(0)));
    }
    await db.insertLocal('entree_financiere', {
      'id_malade': malade.id,
      'mois_concerne': moisConcerne,
      'montant': montant,
      'date': d,
    });
  }

  /// Enregistre un versement de droit d'admission (une fois, pas de mois).
  Future<void> recordDroitAdmission({
    required Malade malade,
    required double montant,
    DateTime? date,
  }) async {
    if (montant <= 0) throw const ScanException(Mg.financementMontantInvalid);
    final d = dayString(date ?? _clock());
    if (d.compareTo(today()) > 0) throw const ScanException(Mg.adidyDateFuture);
    await db.insertLocal('entree_financiere', {
      'id_malade': malade.id,
      'mois_concerne': null,
      'montant': montant,
      'date': d,
    });
  }

  /// Enregistre une rentrée libre (don, cotisation...), pas liée à un
  /// malade. [nom] (qui) et [motif] (pourquoi) sont tous deux facultatifs.
  Future<void> recordFidirana({
    required double montant,
    String? nom,
    String? motif,
    DateTime? date,
  }) async {
    if (montant <= 0) throw const ScanException(Mg.financementMontantInvalid);
    final d = dayString(date ?? _clock());
    if (d.compareTo(today()) > 0) throw const ScanException(Mg.adidyDateFuture);
    await db.insertLocal('entree_financiere', {
      'id_malade': null,
      'mois_concerne': null,
      'nom': _clean(nom),
      'motif': _clean(motif),
      'montant': montant,
      'date': d,
    });
  }

  /// Rentrées non liées à un malade, les plus récentes d'abord : rentrées
  /// libres et adidy en argent. Pour ces dernières, `adidy_type` (nom du
  /// type) et `adidy_payeur` (Mpiandry ou Fiangonana) sont lus par jointure
  /// sur le versement, jamais recopiés dans la rentrée ; tous deux `null`
  /// pour une rentrée libre.
  Future<List<Map<String, Object?>>> listFidirana() async {
    final database = await db.database;
    return database.rawQuery('''
      SELECT e.*,
        t.nom AS adidy_type,
        CASE
          WHEN v.id_mpiandry IS NOT NULL
            THEN TRIM(COALESCE(m.nom, '') || ' ' || COALESCE(m.prenom, ''))
          ELSE COALESCE(f.nom_fiangonana, f.nom)
        END AS adidy_payeur
      FROM entree_financiere e
      LEFT JOIN adidy_versement v ON v.id_versement = e.id_versement
      LEFT JOIN type_adidy t ON t.id_type_adidy = v.id_type_adidy
      LEFT JOIN mpiandry m ON m.id_mpiandry = v.id_mpiandry
      LEFT JOIN fiangonana f ON f.id_fiangonana = v.id_fiangonana
      WHERE e.id_malade IS NULL
      ORDER BY e.date DESC, e.id_entree DESC
    ''');
  }
}
