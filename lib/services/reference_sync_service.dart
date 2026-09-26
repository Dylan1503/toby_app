import '../database/database_helper.dart';
import 'api_client.dart';
import 'settings_store.dart';
import '../l10n/mg.dart';

class TobyInfo {
  const TobyInfo({
    required this.id,
    required this.nom,
    required this.numSinoda,
    this.nomSinoda,
  });

  factory TobyInfo.fromJson(Map<String, dynamic> json) => TobyInfo(
        id: (json['id_toby'] as num).toInt(),
        nom: json['nom'] as String,
        numSinoda: (json['num_sinoda'] as num).toInt(),
        nomSinoda: json['nom_sinoda'] as String?,
      );

  final int id;
  final String nom;
  final int numSinoda;
  final String? nomSinoda;
}

/// Téléchargement unique des données de référence (Toby, mpiandry,
/// fiangonana) depuis l'API Laravel vers SQLite. Reprenable : le curseur
/// `after_id` est sauvegardé après chaque page.
class ReferenceSyncService {
  ReferenceSyncService({
    required this.api,
    required this.db,
    required this.settings,
    this.pageSize = 500,
  });

  final ApiClient api;
  final DatabaseHelper db;
  final SettingsStore settings;
  final int pageSize;

  static const _tables = ['mpiandry', 'fiangonana'];

  Future<List<TobyInfo>> fetchTobyList() async {
    final json = await api.getJson('/toby');
    return (json['data'] as List)
        .map((e) => TobyInfo.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> selectToby(TobyInfo toby) => settings.saveToby(
        id: toby.id,
        numSinoda: toby.numSinoda,
        nom: toby.nom,
      );

  /// [onProgress] reçoit le nombre de lignes présentes localement pour la table.
  /// L'indicateur « prêt » n'est posé qu'après la dernière page de la dernière table.
  Future<void> downloadReference({
    void Function(String table, int count)? onProgress,
  }) async {
    for (final table in _tables) {
      if (settings.isTableDone(table)) continue;
      await _downloadTable(table, onProgress);
      await settings.setTableDone(table);
    }
    await settings.setReferenceReady();
  }

  Future<void> _downloadTable(
    String table,
    void Function(String table, int count)? onProgress,
  ) async {
    var after = settings.cursor(table);
    onProgress?.call(table, await db.count(table));

    while (true) {
      final json = await api.getJson('/$table', {
        'after_id': '$after',
        'limit': '$pageSize',
      });
      final rows = (json['data'] as List)
          .map((e) => Map<String, Object?>.from(e as Map))
          .toList();

      if (table == 'mpiandry') {
        await db.upsertMpiandry(rows);
      } else {
        await db.upsertFiangonana(rows);
      }

      final next = (json['next_after_id'] as num?)?.toInt();
      onProgress?.call(table, await db.count(table));
      if (next == null) return;
      if (next <= after) {
        throw ApiException(Mg.invalidCursor);
      }
      after = next;
      await settings.setCursor(table, after);
    }
  }
}
