import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import 'api_client.dart';
import 'settings_store.dart';

/// Restaure, depuis le serveur, tout ce que ce Toby a déjà synchronisé — pour
/// un téléphone neuf (perdu, cassé, app réinstallée) : l'app ne retélécharge
/// jamais ses propres données après les avoir envoyées, donc sans ça elles
/// seraient perdues pour de bon alors qu'elles existent toujours côté
/// serveur. Déclenché à la main par le gérant (bouton « Restaurer » dans
/// Alefa), jamais automatique ; peut être relancé sans risque — une ligne
/// déjà présente localement (retrouvée par son `uuid`) est juste mise à
/// jour, jamais dupliquée.
class RestoreService {
  RestoreService({required this.api, required this.db, required this.settings});

  final ApiClient api;
  final DatabaseHelper db;
  final SettingsStore settings;

  /// Tables sans dépendance envers une autre table locale : restaurables
  /// directement par `uuid`. `birao`, `presence_formation`, `adidy_versement`
  /// et `entree_financiere` ont chacune un traitement à part (voir plus bas).
  static const _independentTables = [
    'malade',
    'formation',
    'bien_permanent',
    'bien_non_permanent',
    'presence_mpiandry',
    'toby_tantara',
    'dirigeant_toby',
    'type_adidy',
    'depense',
    'financement_config',
  ];

  Future<int> restore() async {
    final idToby = settings.idToby;
    if (idToby == null) return 0;
    final body = await api.getJson('/restore', {'id_toby': '$idToby'});

    var count = 0;
    final database = await db.database;
    await database.transaction((txn) async {
      for (final table in _independentTables) {
        count += await _upsertByUuid(txn, table, body[table]);
      }
      count += await _restoreBirao(txn, body['birao']);
      count += await _restorePresenceFormation(txn, body['presence_formation']);
      count += await _restoreAdidyVersement(txn, body['adidy_versement']);
      count += await _restoreEntreeFinanciere(txn, body['entree_financiere']);
    });
    return count;
  }

  Future<Map<String, int>> _uuidToId(
    Transaction txn,
    String table,
    String idColumn,
  ) async {
    final rows = await txn.query(table, columns: ['uuid', idColumn]);
    return {for (final r in rows) r['uuid'] as String: r[idColumn] as int};
  }

  Future<int> _upsertByUuid(Transaction txn, String table, Object? rowsJson) async {
    final rows = (rowsJson as List?) ?? const [];
    var count = 0;
    for (final row in rows) {
      final r = Map<String, Object?>.from(row as Map);
      final values = {...r, 'is_synced': 1};
      final changed = await txn.update(
        table,
        values,
        where: 'uuid = ?',
        whereArgs: [r['uuid']],
      );
      if (changed == 0) await txn.insert(table, values);
      count++;
    }
    return count;
  }

  /// Birao est pré-rempli (7 lignes vides, chacune avec son propre `uuid`
  /// local) dès la création de la base : sur un téléphone neuf, ces lignes
  /// existent déjà mais avec un `uuid` différent de celui du serveur. On
  /// retrouve donc la bonne ligne par `poste` (unique), pas par `uuid` — et
  /// on adopte l'uuid du serveur pour que les prochains envois mettent à
  /// jour la même ligne côté serveur plutôt que d'en créer une nouvelle.
  Future<int> _restoreBirao(Transaction txn, Object? rowsJson) async {
    final rows = (rowsJson as List?) ?? const [];
    var count = 0;
    for (final row in rows) {
      final r = Map<String, Object?>.from(row as Map);
      final changed = await txn.update(
        'birao',
        {...r, 'is_synced': 1},
        where: 'poste = ?',
        whereArgs: [r['poste']],
      );
      if (changed > 0) count++;
    }
    return count;
  }

  Future<int> _restorePresenceFormation(Transaction txn, Object? rowsJson) async {
    final rows = (rowsJson as List?) ?? const [];
    if (rows.isEmpty) return 0;
    final formationIds = await _uuidToId(txn, 'formation', 'id_formation');
    var count = 0;
    for (final row in rows) {
      final r = Map<String, Object?>.from(row as Map);
      final idFormation = formationIds[r['formation_uuid']];
      if (idFormation == null) continue; // formation pas (encore) restaurée
      final values = {
        'uuid': r['uuid'],
        'id_formation': idFormation,
        'id_mpiandry': r['id_mpiandry'],
        'date': r['date'],
        'is_synced': 1,
      };
      final changed = await txn.update(
        'presence_formation',
        values,
        where: 'uuid = ?',
        whereArgs: [r['uuid']],
      );
      if (changed == 0) await txn.insert('presence_formation', values);
      count++;
    }
    return count;
  }

  Future<int> _restoreAdidyVersement(Transaction txn, Object? rowsJson) async {
    final rows = (rowsJson as List?) ?? const [];
    if (rows.isEmpty) return 0;
    final typeIds = await _uuidToId(txn, 'type_adidy', 'id_type_adidy');
    var count = 0;
    for (final row in rows) {
      final r = Map<String, Object?>.from(row as Map);
      final idType = typeIds[r['type_adidy_uuid']];
      if (idType == null) continue; // type pas (encore) restauré
      final values = {
        'uuid': r['uuid'],
        'id_type_adidy': idType,
        'id_mpiandry': r['id_mpiandry'],
        'id_fiangonana': r['id_fiangonana'],
        'montant': r['montant'],
        'date': r['date'],
        'mois_concerne': r['mois_concerne'],
        'is_synced': 1,
      };
      final changed = await txn.update(
        'adidy_versement',
        values,
        where: 'uuid = ?',
        whereArgs: [r['uuid']],
      );
      if (changed == 0) await txn.insert('adidy_versement', values);
      count++;
    }
    return count;
  }

  Future<int> _restoreEntreeFinanciere(Transaction txn, Object? rowsJson) async {
    final rows = (rowsJson as List?) ?? const [];
    if (rows.isEmpty) return 0;
    final maladeIds = await _uuidToId(txn, 'malade', 'id_malade');
    // adidy_versement est restaurée avant (voir `restore`) : ses nouveaux
    // ids locaux sont déjà connus. Versement introuvable : la rentrée est
    // gardée sans lien, elle compte toujours dans le solde (l'argent a bien
    // été reçu).
    final versementIds = await _uuidToId(txn, 'adidy_versement', 'id_versement');
    var count = 0;
    for (final row in rows) {
      final r = Map<String, Object?>.from(row as Map);
      final maladeUuid = r['malade_uuid'];
      final versementUuid = r['versement_uuid'];
      final values = {
        'uuid': r['uuid'],
        'id_malade': maladeUuid == null ? null : maladeIds[maladeUuid],
        'id_versement': versementUuid == null ? null : versementIds[versementUuid],
        'mois_concerne': r['mois_concerne'],
        'nom': r['nom'],
        'motif': r['motif'],
        'montant': r['montant'],
        'date': r['date'],
        'is_synced': 1,
      };
      final changed = await txn.update(
        'entree_financiere',
        values,
        where: 'uuid = ?',
        whereArgs: [r['uuid']],
      );
      if (changed == 0) await txn.insert('entree_financiere', values);
      count++;
    }
    return count;
  }
}
