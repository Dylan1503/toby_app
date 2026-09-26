import '../database/database_helper.dart';
import '../utils/uuid.dart';
import '../l10n/mg.dart';

/// Erreur affichable telle quelle au gérant.
class ScanException implements Exception {
  const ScanException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Titulaire d'une carte : retrouvé par `num_carte`, et seulement s'il est
/// verrouillé (le numéro d'un mpiandry non verrouillé peut encore changer,
/// sa carte n'est donc pas fiable).
Future<Map<String, Object?>> findCardHolder(
  DatabaseHelper db,
  String numCarte,
) async {
  final m = await db.findMpiandryByNumCarte(numCarte);
  if (m == null) throw const ScanException(Mg.mpiandryUnknown);
  if (m['verrouiller'] != 1) {
    throw const ScanException(Mg.cardNotValid);
  }
  return m;
}

/// Mpiandry retrouvé par son numéro de carte, avec sa présence en cours
/// éventuelle (entrée sans sortie).
class MpiandryScan {
  const MpiandryScan(this.mpiandry, this.openPresence);

  final Map<String, Object?> mpiandry;
  final Map<String, Object?>? openPresence;

  int get id => mpiandry['id_mpiandry'] as int;
  String get numCarte => mpiandry['num_carte'] as String;
  bool get isPresent => openPresence != null;

  String get fullName =>
      '${mpiandry['nom'] ?? ''} ${mpiandry['prenom'] ?? ''}'.trim();

  String get nomFiangonana => (mpiandry['nom_fiangonana'] as String?) ?? '';

  DateTime? get presentSince {
    final raw = openPresence?['date_entree'] as String?;
    return raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  }
}

/// Présence des mpiandry dans le Toby : un scan crée une entrée, le scan
/// suivant pose la sortie sur le même enregistrement.
///
/// Les dates sont stockées en UTC (ISO 8601) et affichées en heure locale.
class PresenceService {
  PresenceService(this.db);

  final DatabaseHelper db;

  Future<MpiandryScan> lookup(String numCarte) async {
    final m = await findCardHolder(db, numCarte);
    final database = await db.database;
    final open = await database.query(
      'presence_mpiandry',
      where: 'id_mpiandry = ? AND date_sortie IS NULL',
      whereArgs: [m['id_mpiandry']],
      orderBy: 'id_presence DESC',
      limit: 1,
    );
    return MpiandryScan(m, open.isEmpty ? null : open.first);
  }

  Future<void> checkIn(MpiandryScan scan, {DateTime? now}) async {
    final database = await db.database;
    await database.transaction((txn) async {
      final open = await txn.query(
        'presence_mpiandry',
        where: 'id_mpiandry = ? AND date_sortie IS NULL',
        whereArgs: [scan.id],
        limit: 1,
      );
      if (open.isNotEmpty) throw const ScanException(Mg.alreadyPresent);
      await txn.insert('presence_mpiandry', {
        'uuid': newUuid(),
        'id_mpiandry': scan.id,
        'date_entree': _stamp(now),
        'is_synced': 0,
      });
    });
  }

  Future<void> checkOut(MpiandryScan scan, {DateTime? now}) async {
    final open = scan.openPresence;
    if (open == null) throw const ScanException(Mg.noOpenEntry);
    final database = await db.database;
    final changed = await database.update(
      'presence_mpiandry',
      {'date_sortie': _stamp(now), 'is_synced': 0},
      where: 'id_presence = ? AND date_sortie IS NULL',
      whereArgs: [open['id_presence']],
    );
    if (changed == 0) throw const ScanException(Mg.exitAlreadyRecorded);
  }

  /// Mpiandry actuellement présents (entrée sans sortie), les plus récents d'abord.
  Future<List<Map<String, Object?>>> currentlyPresent() async {
    final database = await db.database;
    return database.rawQuery('''
      SELECT p.id_presence, p.date_entree, m.nom, m.prenom, m.num_carte
      FROM presence_mpiandry p
      JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
      WHERE p.date_sortie IS NULL
      ORDER BY p.date_entree DESC
    ''');
  }

  String _stamp(DateTime? now) => (now ?? DateTime.now()).toUtc().toIso8601String();
}
