import '../database/database_helper.dart';
import '../utils/dates.dart';
import 'presence_service.dart';
import 'type_adidy_service.dart';
import '../l10n/mg.dart';

/// Progression d'un type d'adidy pour une personne, sur une année donnée.
///
/// Journalier/annuel : [total] = somme de tous les versements de l'année
/// (via leur date de paiement) face à la cible du type, le rythme réel des
/// paiements n'ayant pas d'importance. Mensuel : [total] = somme des
/// versements via leur *mois concerné* (pas leur date de paiement — un
/// versement de mars peut couvrir janvier), et [parMois] détaille le total
/// par mois (clé 1-12) pour afficher quels mois sont payés — sauf si
/// [TypeAdidy.cibleRepetee], où [total] perd son sens (voir [monthsDone]).
class AdidyProgress {
  const AdidyProgress({required this.type, required this.total, this.parMois});

  final TypeAdidy type;
  final double total;
  final Map<int, double>? parMois;

  /// Cible répétée (mensuel seulement) : nombre de mois de l'année où ce
  /// mois, à lui seul, a atteint la cible (ex. 1 akoho/mois : combien de
  /// mois ont bien reçu leur akoho).
  int get monthsDone =>
      (parMois ?? const {}).values.where((v) => v >= type.cible).length;

  bool get atteint =>
      type.cibleRepetee ? monthsDone >= 12 : total >= type.cible;
}

/// Suivi des versements d'adidy, pour les Mpiandry et les Fiangonana.
class AdidyService {
  AdidyService(this.db, {TypeAdidyService? types, DateTime Function()? clock})
      : types = types ?? TypeAdidyService(db),
        _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final TypeAdidyService types;
  final DateTime Function() _clock;

  String today() => dayString(_clock());
  int currentYear() => _clock().year;

  Future<List<AdidyProgress>> progressForMpiandry(int idMpiandry, {int? annee}) =>
      _progress(pourMpiandry: true, idColumn: 'id_mpiandry', id: idMpiandry, annee: annee);

  Future<List<AdidyProgress>> progressForFiangonana(int idFiangonana, {int? annee}) =>
      _progress(
        pourMpiandry: false,
        idColumn: 'id_fiangonana',
        id: idFiangonana,
        annee: annee,
      );

  /// La progression de chaque type actif, pour la personne/entité [id],
  /// sur l'année [annee] (année en cours par défaut).
  Future<List<AdidyProgress>> _progress({
    required bool pourMpiandry,
    required String idColumn,
    required int id,
    int? annee,
  }) async {
    final year = annee ?? currentYear();
    final activeTypes = await types.list(pourMpiandry: pourMpiandry);
    final database = await db.database;
    final result = <AdidyProgress>[];
    for (final type in activeTypes) {
      if (type.periodicite == 'mensuel') {
        final rows = await database.rawQuery('''
          SELECT mois_concerne, SUM(montant) AS total FROM adidy_versement
          WHERE id_type_adidy = ? AND $idColumn = ? AND mois_concerne LIKE ?
          GROUP BY mois_concerne
        ''', [type.id, id, '$year-%']);
        final parMois = <int, double>{};
        var total = 0.0;
        for (final r in rows) {
          final month = int.parse((r['mois_concerne'] as String).split('-')[1]);
          final amount = (r['total'] as num).toDouble();
          parMois[month] = amount;
          total += amount;
        }
        result.add(AdidyProgress(type: type, total: total, parMois: parMois));
      } else {
        final rows = await database.rawQuery('''
          SELECT COALESCE(SUM(montant), 0) AS total FROM adidy_versement
          WHERE id_type_adidy = ? AND $idColumn = ? AND date LIKE ?
        ''', [type.id, id, '$year-%']);
        result.add(AdidyProgress(
          type: type,
          total: (rows.first['total'] as num).toDouble(),
        ));
      }
    }
    return result;
  }

  Future<void> recordVersementMpiandry({
    required int idTypeAdidy,
    required int idMpiandry,
    required double montant,
    DateTime? date,
    int? moisConcerne,
  }) =>
      _recordVersement(
        idTypeAdidy: idTypeAdidy,
        idColumn: 'id_mpiandry',
        id: idMpiandry,
        montant: montant,
        date: date,
        moisConcerne: moisConcerne,
      );

  Future<void> recordVersementFiangonana({
    required int idTypeAdidy,
    required int idFiangonana,
    required double montant,
    DateTime? date,
    int? moisConcerne,
  }) =>
      _recordVersement(
        idTypeAdidy: idTypeAdidy,
        idColumn: 'id_fiangonana',
        id: idFiangonana,
        montant: montant,
        date: date,
        moisConcerne: moisConcerne,
      );

  /// Enregistre un versement pour un type donné, à la date [date] (aujourd'hui
  /// par défaut, jamais dans le futur). Pour un type mensuel, [moisConcerne]
  /// (1-12, le mois que ce versement couvre — pas forcément le mois de
  /// [date]) est obligatoire ; ignoré pour les autres périodicités.
  ///
  /// Type en argent ([TypeAdidy.estArgent]) : le versement crée aussi sa
  /// rentrée dans `entree_financiere`, à la même [date] (le jour où l'argent
  /// entre en caisse, pas le mois couvert), pour que le solde la compte.
  Future<void> _recordVersement({
    required int idTypeAdidy,
    required String idColumn,
    required int id,
    required double montant,
    DateTime? date,
    int? moisConcerne,
  }) async {
    if (montant <= 0) throw const ScanException(Mg.adidyMontantInvalid);
    final d = dayString(date ?? _clock());
    if (d.compareTo(today()) > 0) {
      throw const ScanException(Mg.adidyDateFuture);
    }

    final type = await types.find(idTypeAdidy);
    String? moisValue;
    if (type?.periodicite == 'mensuel') {
      if (moisConcerne == null || moisConcerne < 1 || moisConcerne > 12) {
        throw const ScanException(Mg.adidyMonthRequired);
      }
      moisValue = '${currentYear()}-${moisConcerne.toString().padLeft(2, '0')}';
    }

    // Une seule transaction : une coupure entre les deux écritures laisserait
    // sinon un versement en argent absent du solde.
    final database = await db.database;
    await database.transaction((txn) async {
      final idVersement = await db.insertLocal(
        'adidy_versement',
        {
          'id_type_adidy': idTypeAdidy,
          idColumn: id,
          'montant': montant,
          'date': d,
          'mois_concerne': moisValue,
        },
        txn: txn,
      );
      if (type?.estArgent ?? false) {
        await db.insertLocal(
          'entree_financiere',
          {'id_versement': idVersement, 'montant': montant, 'date': d},
          txn: txn,
        );
      }
    });
  }

  /// Fiangonana dont le nom correspond à [query], dans le Sinoda [numSinoda]
  /// du Toby (une Fiangonana d'un autre Sinoda n'a rien à faire ici).
  Future<List<Map<String, Object?>>> searchFiangonana(
    String query, {
    required int numSinoda,
  }) =>
      db.searchFiangonana(query, numSinoda: numSinoda);
}
