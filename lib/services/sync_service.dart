import 'dart:io';

import '../database/database_helper.dart';
import 'api_client.dart';
import 'settings_store.dart';

/// Tables envoyées par la synchronisation manuelle, dans l'ordre d'envoi
/// (sans effet côté serveur, qui reçoit tout en un seul paquet, mais gardé
/// lisible : présence, formations, malades, biens).
const _syncedTables = [
  'presence_mpiandry',
  'formation',
  'presence_formation',
  'malade',
  'bien_permanent',
  'bien_non_permanent',
  'toby_tantara',
  'birao',
  'dirigeant_toby',
  'type_adidy',
  'adidy_versement',
  'entree_financiere',
  'financement_config',
  'depense',
];

/// Colonnes locales à ne jamais envoyer : identifiant auto-incrémenté (propre
/// au téléphone, sans signification côté serveur) et `is_synced`.
const _localOnlyColumns = {
  'is_synced',
  'id_malade',
  'id_bien',
  'id_presence',
  'id_formation',
  'id_tantara',
  'id_birao',
  'id_dirigeant',
  'id_type_adidy',
  'id_versement',
  'id_entree',
  'id_config',
  'id_depense',
};

/// Envoi manuel des données saisies vers le serveur Laravel (`POST
/// /api/mobile/sync`). Chaque ligne porte un `uuid` : la renvoyer après un
/// échec ne crée jamais de doublon côté serveur.
class SyncService {
  SyncService({
    required this.api,
    required this.db,
    required this.settings,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ApiClient api;
  final DatabaseHelper db;
  final SettingsStore settings;
  final DateTime Function() _clock;

  /// Nombre de lignes en attente d'envoi, toutes catégories confondues
  /// (photos comprises, même si leur envoi suit un circuit à part).
  Future<int> countPending() async {
    var total = 0;
    for (final table in _syncedTables) {
      total += (await _pendingRows(table)).length;
    }
    total += (await db.unsynced('toby_photo')).length;
    return total;
  }

  /// Envoie tout ce qui est en attente. Ne fait rien (et ne crée pas de
  /// ligne d'historique) s'il n'y a rien à envoyer.
  ///
  /// Échec : l'historique garde la trace de la tentative (via [statut]
  /// `Echec`) et aucune ligne locale n'est marquée envoyée ; l'appelant peut
  /// relancer [push] plus tard sans perte ni doublon.
  Future<int> push() async {
    final idToby = settings.idToby;
    if (idToby == null) return 0;

    final rowsByTable = <String, List<Map<String, Object?>>>{};
    for (final table in _syncedTables) {
      final rows = await _pendingRows(table);
      if (rows.isNotEmpty) rowsByTable[table] = rows;
    }
    final pendingPhotos = await db.unsynced('toby_photo');
    if (rowsByTable.isEmpty && pendingPhotos.isEmpty) return 0;

    var sent = 0;
    if (rowsByTable.isNotEmpty) {
      final syncId = await _openAttempt();
      try {
        final body = <String, Object?>{'id_toby': idToby};
        for (final entry in rowsByTable.entries) {
          body[entry.key] = entry.value.map(_toPayload).toList();
        }
        await api.postJson('/sync', body);

        for (final entry in rowsByTable.entries) {
          final uuids = [for (final r in entry.value) r['uuid'] as String];
          await db.markSynced(entry.key, uuids);
          sent += uuids.length;
        }
        await _closeAttempt(syncId, success: true);
      } catch (_) {
        await _closeAttempt(syncId, success: false);
        rethrow;
      }
    }

    sent += await _pushPhotos(idToby, pendingPhotos);
    return sent;
  }

  /// Envoi des photos en attente — indépendant du lot JSON ci-dessus
  /// (fichiers binaires, en `multipart`, voir `ApiClient.postFile`), donc
  /// tenté même si aucune autre table n'a rien à envoyer. Contrairement au
  /// lot JSON, ce n'est pas tout-ou-rien : chaque photo envoyée avec succès
  /// disparaît entièrement du téléphone (fichier et ligne, voir
  /// `TobyPhotoService`) ; une photo en échec reste en attente pour le
  /// prochain Alefa, sans empêcher les autres d'être envoyées.
  Future<int> _pushPhotos(
    int idToby,
    List<Map<String, Object?>> pendingPhotos,
  ) async {
    if (pendingPhotos.isEmpty) return 0;
    var sent = 0;
    final database = await db.database;
    for (final row in pendingPhotos) {
      final idPhoto = row['id_photo'];
      try {
        final file = File(row['chemin_local'] as String);
        if (await file.exists()) {
          await api.postFile(
            '/toby-photo',
            field: 'photo',
            file: file,
            fields: {'id_toby': '$idToby', 'uuid': row['uuid'] as String},
          );
          await file.delete();
        }
        await database.delete(
          'toby_photo',
          where: 'id_photo = ?',
          whereArgs: [idPhoto],
        );
        sent++;
      } catch (_) {
        // Fichier déjà introuvable ou envoi en échec : laissée en attente.
      }
    }
    return sent;
  }

  /// Historique des tentatives d'envoi, la plus récente d'abord.
  Future<List<Map<String, Object?>>> history() async {
    final database = await db.database;
    return database.query('synchronisation', orderBy: 'id_sync DESC');
  }

  Future<List<Map<String, Object?>>> _pendingRows(String table) {
    if (table == 'presence_formation') {
      // La formation liée n'a pas d'identifiant serveur avant sa propre
      // synchro : on envoie son `uuid` plutôt que l'id local du téléphone.
      return db.database.then((d) => d.rawQuery('''
        SELECT pf.*, f.uuid AS formation_uuid
        FROM presence_formation pf
        JOIN formation f ON f.id_formation = pf.id_formation
        WHERE pf.is_synced = 0
      '''));
    }
    if (table == 'adidy_versement') {
      // Même raisonnement : le type d'adidy lié n'a pas d'identifiant serveur
      // avant sa propre synchro, on envoie son `uuid`.
      return db.database.then((d) => d.rawQuery('''
        SELECT v.*, t.uuid AS type_adidy_uuid
        FROM adidy_versement v
        JOIN type_adidy t ON t.id_type_adidy = v.id_type_adidy
        WHERE v.is_synced = 0
      '''));
    }
    if (table == 'entree_financiere') {
      // Le malade lié (loyer, droit d'admission) n'a pas forcément
      // d'identifiant serveur avant sa propre synchro : on envoie son uuid.
      // Pas de lien pour une rentrée libre (id_malade NULL). Même chose pour
      // le versement d'adidy en argent qui a créé la rentrée : son uuid.
      return db.database.then((d) => d.rawQuery('''
        SELECT e.*, m.uuid AS malade_uuid, v.uuid AS versement_uuid
        FROM entree_financiere e
        LEFT JOIN malade m ON m.id_malade = e.id_malade
        LEFT JOIN adidy_versement v ON v.id_versement = e.id_versement
        WHERE e.is_synced = 0
      '''));
    }
    return db.unsynced(table);
  }

  Map<String, Object?> _toPayload(Map<String, Object?> row) {
    final copy = Map<String, Object?>.from(row);
    copy.removeWhere((key, _) => _localOnlyColumns.contains(key));
    return copy;
  }

  /// Reprend la tentative en cours (créée au premier échec) plutôt que d'en
  /// ouvrir une nouvelle à chaque pression sur « Andramo indray », pour que
  /// `nombre_tentatives` compte bien les essais successifs du même envoi.
  Future<int> _openAttempt() async {
    final database = await db.database;
    final ongoing = await database.query(
      'synchronisation',
      where: "statut != 'Envoye'",
      orderBy: 'id_sync DESC',
      limit: 1,
    );
    if (ongoing.isNotEmpty) {
      final id = ongoing.first['id_sync'] as int;
      await database.update(
        'synchronisation',
        {
          'statut': 'EnAttente',
          'nombre_tentatives': (ongoing.first['nombre_tentatives'] as int) + 1,
        },
        where: 'id_sync = ?',
        whereArgs: [id],
      );
      return id;
    }
    return database.insert('synchronisation', {
      'date_creation_locale': _clock().toUtc().toIso8601String(),
      'statut': 'EnAttente',
      'nombre_tentatives': 1,
    });
  }

  Future<void> _closeAttempt(int id, {required bool success}) async {
    final database = await db.database;
    await database.update(
      'synchronisation',
      {
        'statut': success ? 'Envoye' : 'Echec',
        if (success) 'date_envoi_serveur': _clock().toUtc().toIso8601String(),
      },
      where: 'id_sync = ?',
      whereArgs: [id],
    );
  }
}
