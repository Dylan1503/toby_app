import '../database/database_helper.dart';
import '../utils/dates.dart';
import '../utils/uuid.dart';
import '../l10n/mg.dart';

/// Erreur affichable telle quelle au gérant.
class ScanException implements Exception {
  const ScanException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Titulaire d'une carte : retrouvé par `num_carte`. Scannable que le
/// mpiandry soit verrouillé ou non (confirmé par l'encadreur le 2026-10-08 :
/// un numéro non verrouillé peut encore changer côté SaFiF, mais ça ne doit
/// pas empêcher le scan ici).
Future<Map<String, Object?>> findCardHolder(
  DatabaseHelper db,
  String numCarte,
) async {
  final m = await db.findMpiandryByNumCarte(numCarte);
  if (m == null) throw const ScanException(Mg.mpiandryUnknown);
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

/// Un séjour d'un mpiandry au Toby : une entrée et, une fois parti, une sortie.
/// Les dates sont en heure locale.
class PresenceStay {
  const PresenceStay({
    required this.id,
    required this.fullName,
    required this.numCarte,
    required this.nomFiangonana,
    required this.entree,
    this.sortie,
  });

  final int id;
  final String fullName;
  final String numCarte;
  final String nomFiangonana;
  final DateTime entree;

  /// Null tant que le mpiandry n'est pas parti.
  final DateTime? sortie;

  bool get isPresent => sortie == null;
}

/// Mpiandry arrivés le même jour et repartis le même jour (ou encore là) :
/// ils forment un groupe, affiché « du 26 au 28 » avec sa liste. Un mpiandry
/// qui arrive pendant le séjour d'un autre groupe (arrivée le 27 alors que
/// d'autres sont là du 26 au 28) forme son propre groupe.
class PresenceGroup {
  const PresenceGroup({
    required this.entryDay,
    required this.exitDay,
    required this.members,
  });

  /// Jour d'arrivée, `YYYY-MM-DD` (jour local).
  final String entryDay;

  /// Jour de départ ; null tant que les membres sont encore là.
  final String? exitDay;

  /// Les membres, dans l'ordre d'arrivée puis par nom.
  final List<PresenceStay> members;

  bool get isOngoing => exitDay == null;
}

/// Regroupe des séjours par (jour d'arrivée, jour de départ). Les groupes sont
/// classés du plus récent au plus ancien ; pour un même jour d'arrivée, ceux
/// qui sont encore là passent d'abord.
List<PresenceGroup> groupStays(List<PresenceStay> stays) {
  final byKey = <String, List<PresenceStay>>{};
  for (final s in stays) {
    final key = '${dayString(s.entree)}|'
        '${s.sortie == null ? '' : dayString(s.sortie!)}';
    (byKey[key] ??= []).add(s);
  }
  final groups = byKey.entries.map((e) {
    final parts = e.key.split('|');
    final members = [...e.value]..sort((a, b) {
        final c = a.entree.compareTo(b.entree);
        return c != 0 ? c : a.fullName.compareTo(b.fullName);
      });
    return PresenceGroup(
      entryDay: parts[0],
      exitDay: parts[1].isEmpty ? null : parts[1],
      members: members,
    );
  }).toList();
  groups.sort((a, b) {
    final c = b.entryDay.compareTo(a.entryDay);
    if (c != 0) return c;
    if (a.isOngoing != b.isOngoing) return a.isOngoing ? -1 : 1;
    return (b.exitDay ?? '').compareTo(a.exitDay ?? '');
  });
  return groups;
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
      SELECT p.id_presence, p.date_entree, m.nom, m.prenom, m.num_carte,
             m.nom_fiangonana
      FROM presence_mpiandry p
      JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
      WHERE p.date_sortie IS NULL
      ORDER BY p.date_entree DESC
    ''');
  }

  /// Tous les séjours (entrée et sortie), les plus récents d'abord.
  Future<List<PresenceStay>> history() async {
    final database = await db.database;
    final rows = await database.rawQuery('''
      SELECT p.id_presence, p.date_entree, p.date_sortie,
             m.nom, m.prenom, m.num_carte, m.nom_fiangonana
      FROM presence_mpiandry p
      JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
      ORDER BY p.date_entree DESC, p.id_presence DESC
    ''');
    return rows.map((r) {
      final sortie = r['date_sortie'] as String?;
      return PresenceStay(
        id: r['id_presence'] as int,
        fullName: '${r['nom'] ?? ''} ${r['prenom'] ?? ''}'.trim(),
        numCarte: '${r['num_carte']}',
        nomFiangonana: (r['nom_fiangonana'] as String?) ?? '',
        entree: DateTime.parse(r['date_entree'] as String).toLocal(),
        sortie: sortie == null ? null : DateTime.parse(sortie).toLocal(),
      );
    }).toList();
  }

  /// L'historique présenté par groupes : « du 26 au 28 » + la liste des
  /// mpiandry de ce séjour, puis ceux qui les ont remplacés, etc.
  Future<List<PresenceGroup>> historyGroups() async =>
      groupStays(await history());

  String _stamp(DateTime? now) => (now ?? DateTime.now()).toUtc().toIso8601String();
}
