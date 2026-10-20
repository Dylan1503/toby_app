import '../database/database_helper.dart';
import '../utils/dates.dart' as dates;
import '../utils/uuid.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Formation (plusieurs jours possibles). Dates au format `YYYY-MM-DD`
/// (jour calendaire local, comparables comme des chaînes).
class Formation {
  const Formation({
    required this.id,
    required this.titre,
    required this.dateDebut,
    required this.dateFin,
    this.presenceCount = 0,
  });

  factory Formation.fromRow(Map<String, Object?> r) => Formation(
        id: r['id_formation'] as int,
        titre: r['titre'] as String,
        dateDebut: r['date_debut'] as String,
        dateFin: r['date_fin'] as String,
        presenceCount: (r['nb'] as int?) ?? 0,
      );

  final int id;
  final String titre;
  final String dateDebut;
  final String dateFin;
  final int presenceCount;

  bool isOngoingOn(String day) =>
      day.compareTo(dateDebut) >= 0 && day.compareTo(dateFin) <= 0;
}

/// Résultat d'un scan de présence à une formation.
class FormationPresence {
  const FormationPresence({
    required this.id,
    required this.fullName,
    required this.nomFiangonana,
    required this.alreadyRecorded,
  });

  /// Identifiant de la présence créée ; null si elle existait déjà.
  final int? id;
  final String fullName;
  final String nomFiangonana;
  final bool alreadyRecorded;
}

/// Formations et présence des mpiandry : un scan par jour et par formation,
/// sans sortie. Un mpiandry ne peut pas être enregistré deux fois le même
/// jour pour la même formation (contrainte UNIQUE en base en dernier recours).
class FormationService {
  FormationService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  /// Jour calendaire local courant, `YYYY-MM-DD`.
  String today() => dayString(_clock());

  static String dayString(DateTime d) => dates.dayString(d);

  /// `2026-09-26` → `26/09/2026`.
  static String display(String day) => dates.displayDay(day);

  Future<Formation> create({
    required String titre,
    required DateTime debut,
    required DateTime fin,
  }) async {
    final t = titre.trim();
    if (t.isEmpty) throw const ScanException(Mg.trainingTitleRequired);
    final d = dayString(debut);
    final f = dayString(fin);
    if (f.compareTo(d) < 0) {
      throw const ScanException(Mg.endBeforeStart);
    }
    final id = await db.insertLocal(
      'formation',
      {'titre': t, 'date_debut': d, 'date_fin': f},
    );
    return Formation(id: id, titre: t, dateDebut: d, dateFin: f);
  }

  Future<Formation?> find(int id) async {
    final database = await db.database;
    final rows = await database.rawQuery('''
      SELECT f.*,
        (SELECT COUNT(*) FROM presence_formation p
          WHERE p.id_formation = f.id_formation) AS nb
      FROM formation f WHERE f.id_formation = ?
      LIMIT 1
    ''', [id]);
    return rows.isEmpty ? null : Formation.fromRow(rows.first);
  }

  /// Modifiable tant qu'elle n'a pas encore commencé.
  bool canEdit(Formation f) => f.dateDebut.compareTo(today()) > 0;

  /// Modifie une formation pas encore commencée. Remet la ligne à envoyer,
  /// même si elle avait déjà été synchronisée.
  Future<Formation> update({
    required int id,
    required String titre,
    required DateTime debut,
    required DateTime fin,
  }) async {
    final t = titre.trim();
    if (t.isEmpty) throw const ScanException(Mg.trainingTitleRequired);
    final d = dayString(debut);
    final f = dayString(fin);
    if (f.compareTo(d) < 0) {
      throw const ScanException(Mg.endBeforeStart);
    }

    final database = await db.database;
    final changed = await database.update(
      'formation',
      {'titre': t, 'date_debut': d, 'date_fin': f, 'is_synced': 0},
      where: 'id_formation = ? AND date_debut > ?',
      whereArgs: [id, today()],
    );
    if (changed == 0) throw const ScanException(Mg.trainingLocked);
    return (await find(id))!;
  }

  /// Les plus récentes d'abord, avec le nombre total de présences.
  Future<List<Formation>> list() async {
    final database = await db.database;
    final rows = await database.rawQuery('''
      SELECT f.*,
        (SELECT COUNT(*) FROM presence_formation p
          WHERE p.id_formation = f.id_formation) AS nb
      FROM formation f
      ORDER BY f.date_debut DESC, f.id_formation DESC
    ''');
    return rows.map(Formation.fromRow).toList();
  }

  Future<FormationPresence> registerPresence(
    Formation formation,
    String numCarte,
  ) async {
    final day = today();
    if (!formation.isOngoingOn(day)) {
      throw ScanException(Mg.notOngoing(
        display(formation.dateDebut),
        display(formation.dateFin),
      ));
    }
    final m = await findCardHolder(db, numCarte);
    final name = '${m['nom'] ?? ''} ${m['prenom'] ?? ''}'.trim();
    final nomFiangonana = (m['nom_fiangonana'] as String?) ?? '';

    final database = await db.database;
    return database.transaction((txn) async {
      final exists = await txn.query(
        'presence_formation',
        columns: ['id_presence'],
        where: 'id_mpiandry = ? AND id_formation = ? AND date = ?',
        whereArgs: [m['id_mpiandry'], formation.id, day],
        limit: 1,
      );
      if (exists.isNotEmpty) {
        return FormationPresence(
          id: null,
          fullName: name,
          nomFiangonana: nomFiangonana,
          alreadyRecorded: true,
        );
      }
      final id = await txn.insert('presence_formation', {
        'uuid': newUuid(),
        'id_mpiandry': m['id_mpiandry'],
        'id_formation': formation.id,
        'date': day,
        'is_synced': 0,
      });
      return FormationPresence(
        id: id,
        fullName: name,
        nomFiangonana: nomFiangonana,
        alreadyRecorded: false,
      );
    });
  }

  /// Annule une présence tout juste enregistrée (jamais si déjà synchronisée).
  Future<void> undo(int presenceId) async {
    final database = await db.database;
    await database.delete(
      'presence_formation',
      where: 'id_presence = ? AND is_synced = 0',
      whereArgs: [presenceId],
    );
  }

  /// Présences d'une formation, jour le plus récent d'abord.
  Future<List<Map<String, Object?>>> attendance(Formation formation) async {
    final database = await db.database;
    return database.rawQuery('''
      SELECT p.id_presence, p.date, m.nom, m.prenom, m.num_carte,
             m.nom_fiangonana
      FROM presence_formation p
      JOIN mpiandry m ON m.id_mpiandry = p.id_mpiandry
      WHERE p.id_formation = ?
      ORDER BY p.date DESC, p.id_presence DESC
    ''', [formation.id]);
  }
}
