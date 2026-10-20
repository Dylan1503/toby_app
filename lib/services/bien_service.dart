import '../database/database_helper.dart';
import '../utils/dates.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Bien du Toby. Dates au format `YYYY-MM-DD` (jour local).
///
/// - Permanent : nom, description, date d'acquisition (facultative).
/// - Non permanent (don) : nom, description, donateur en texte libre, date
///   d'entrée, et date de sortie (reprise) vide tant que le bien n'a pas été
///   repris.
class Bien {
  const Bien({
    required this.id,
    required this.permanent,
    required this.nom,
    this.description,
    this.nomDonateur,
    this.date,
    this.dateSortie,
  });

  final int id;
  final bool permanent;
  final String nom;
  final String? description;
  final String? nomDonateur;

  /// Date d'acquisition (permanent, facultative) ou d'entrée (non permanent).
  final String? date;

  /// Date de reprise (non permanent seulement).
  final String? dateSortie;

  bool get isRepris => dateSortie != null;
}

/// Biens permanents et non permanents, saisis localement et à synchroniser.
class BienService {
  BienService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  static String _table(bool permanent) =>
      permanent ? 'bien_permanent' : 'bien_non_permanent';

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  String _checkedName(String nom) {
    final name = nom.trim();
    if (name.isEmpty) throw const ScanException(Mg.goodNameRequired);
    return name;
  }

  void _notFuture(String day, String message) {
    if (day.compareTo(today()) > 0) throw ScanException(message);
  }

  Future<Bien> createPermanent({
    required String nom,
    String? description,
    DateTime? dateAcquisition,
  }) async {
    final name = _checkedName(nom);
    final date = dateAcquisition == null ? null : dayString(dateAcquisition);
    if (date != null) _notFuture(date, Mg.acquisitionFuture);

    final id = await db.insertLocal('bien_permanent', {
      'nom': name,
      'description': _clean(description),
      'date_acquisition': date,
    });
    return (await find(permanent: true, id: id))!;
  }

  Future<Bien> createNonPermanent({
    required String nom,
    required DateTime dateEntree,
    String? description,
    String? nomDonateur,
  }) async {
    final name = _checkedName(nom);
    final entree = dayString(dateEntree);
    _notFuture(entree, Mg.entryFuture);

    final id = await db.insertLocal('bien_non_permanent', {
      'nom': name,
      'description': _clean(description),
      'nom_donateur': _clean(nomDonateur),
      'date_entree': entree,
    });
    return (await find(permanent: false, id: id))!;
  }

  /// Modifie un bien permanent, toujours (pas de notion de sortie). Remet la
  /// ligne à envoyer, même si elle avait déjà été synchronisée.
  Future<Bien> updatePermanent({
    required int id,
    required String nom,
    String? description,
    DateTime? dateAcquisition,
  }) async {
    final name = _checkedName(nom);
    final date = dateAcquisition == null ? null : dayString(dateAcquisition);
    if (date != null) _notFuture(date, Mg.acquisitionFuture);

    final database = await db.database;
    await database.update(
      'bien_permanent',
      {
        'nom': name,
        'description': _clean(description),
        'date_acquisition': date,
        'is_synced': 0,
      },
      where: 'id_bien = ?',
      whereArgs: [id],
    );
    return (await find(permanent: true, id: id))!;
  }

  /// Modifie un bien non permanent encore au Toby. Verrouillé dès que la
  /// date de reprise est posée. Remet la ligne à envoyer, même si elle avait
  /// déjà été synchronisée.
  Future<Bien> updateNonPermanent({
    required int id,
    required String nom,
    required DateTime dateEntree,
    String? description,
    String? nomDonateur,
  }) async {
    final name = _checkedName(nom);
    final entree = dayString(dateEntree);
    _notFuture(entree, Mg.entryFuture);

    final database = await db.database;
    final changed = await database.update(
      'bien_non_permanent',
      {
        'nom': name,
        'description': _clean(description),
        'nom_donateur': _clean(nomDonateur),
        'date_entree': entree,
        'is_synced': 0,
      },
      where: 'id_bien = ? AND date_sortie IS NULL',
      whereArgs: [id],
    );
    if (changed == 0) throw const ScanException(Mg.goodLocked);
    return (await find(permanent: false, id: id))!;
  }

  Bien _fromRow(bool permanent, Map<String, Object?> r) => Bien(
        id: r['id_bien'] as int,
        permanent: permanent,
        nom: r['nom'] as String,
        description: r['description'] as String?,
        nomDonateur: permanent ? null : r['nom_donateur'] as String?,
        date: (permanent ? r['date_acquisition'] : r['date_entree']) as String?,
        dateSortie: permanent ? null : r['date_sortie'] as String?,
      );

  Future<Bien?> find({required bool permanent, required int id}) async {
    final database = await db.database;
    final rows = await database.query(
      _table(permanent),
      where: 'id_bien = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : _fromRow(permanent, rows.first);
  }

  /// Permanents : acquisitions récentes d'abord (sans date en dernier).
  /// Non permanents : ceux encore au Toby d'abord, puis par date d'entrée.
  Future<List<Bien>> list({required bool permanent}) async {
    final database = await db.database;
    final rows = await database.query(
      _table(permanent),
      orderBy: permanent
          ? 'date_acquisition DESC, id_bien DESC'
          : '(date_sortie IS NOT NULL), date_entree DESC, id_bien DESC',
    );
    return rows.map((r) => _fromRow(permanent, r)).toList();
  }

  /// Reprise d'un bien non permanent par son donateur (date de sortie). Remet
  /// la ligne à envoyer, même si elle avait déjà été synchronisée.
  Future<void> recordReprise(Bien bien, DateTime date) async {
    if (bien.permanent) {
      throw const ScanException(Mg.permanentCannotReturn);
    }
    final sortie = dayString(date);
    final entree = bien.date;
    if (entree != null && sortie.compareTo(entree) < 0) {
      throw ScanException(Mg.returnBeforeEntry(displayDay(entree)));
    }
    _notFuture(sortie, Mg.returnFuture);

    final database = await db.database;
    final changed = await database.update(
      'bien_non_permanent',
      {'date_sortie': sortie, 'is_synced': 0},
      where: 'id_bien = ? AND date_sortie IS NULL',
      whereArgs: [bien.id],
    );
    if (changed == 0) throw const ScanException(Mg.returnAlready);
  }
}
