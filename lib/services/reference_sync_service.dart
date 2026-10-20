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

/// Résultat d'une actualisation : nombre de lignes nouvelles ou modifiées
/// reçues par table (0 si rien n'a changé depuis la dernière fois).
class RefreshResult {
  const RefreshResult(this.counts);

  final Map<String, int> counts;

  int get total => counts.values.fold(0, (a, b) => a + b);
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
      final after = settings.cursor(table);
      final maxUpdatedAt = await _fetchPages(
        table,
        after: after,
        persistCursor: true,
        onProgress: onProgress,
      );
      await settings.setTableDone(table);
      // Repère de départ de la prochaine actualisation incrémentale.
      if (maxUpdatedAt != null) {
        await settings.setLastRefreshAt(table, maxUpdatedAt);
      }
    }
    await settings.setReferenceReady();
  }

  /// Retélécharge uniquement les mpiandry/fiangonana nouveaux ou modifiés
  /// depuis le dernier téléchargement/actualisation (`updated_at` côté
  /// serveur). N'avance le repère que si des lignes ont été reçues : en cas
  /// d'échec en cours de route, la prochaine tentative repart du même point,
  /// sans jamais perdre une mise à jour.
  Future<RefreshResult> refreshReference({
    void Function(String table, int count)? onProgress,
  }) async {
    final counts = <String, int>{};
    for (final table in _tables) {
      var fetched = 0;
      final maxUpdatedAt = await _fetchPages(
        table,
        after: 0,
        since: settings.lastRefreshAt(table),
        persistCursor: false,
        onProgress: onProgress,
        onRow: (_) => fetched++,
      );
      counts[table] = fetched;
      if (maxUpdatedAt != null) {
        await settings.setLastRefreshAt(table, maxUpdatedAt);
      }
    }
    return RefreshResult(counts);
  }

  /// Récupère toutes les pages à partir de [after] (et, si [since] est
  /// fourni, limitées aux lignes modifiées depuis cette date). Retourne le
  /// plus grand `updated_at` vu parmi les lignes reçues (null si aucune).
  Future<String?> _fetchPages(
    String table, {
    required int after,
    required bool persistCursor,
    String? since,
    void Function(String table, int count)? onProgress,
    void Function(Map<String, Object?> row)? onRow,
  }) async {
    String? maxUpdatedAt;
    onProgress?.call(table, await db.count(table));

    while (true) {
      final json = await api.getJson('/$table', {
        'after_id': '$after',
        'limit': '$pageSize',
        if (since != null) 'since': since,
      });
      final rows = (json['data'] as List)
          .map((e) => Map<String, Object?>.from(e as Map))
          .toList();

      if (table == 'mpiandry') {
        await db.upsertMpiandry(rows);
      } else {
        await db.upsertFiangonana(rows);
      }
      for (final r in rows) {
        onRow?.call(r);
        final u = r['updated_at'] as String?;
        if (u != null && (maxUpdatedAt == null || u.compareTo(maxUpdatedAt) > 0)) {
          maxUpdatedAt = u;
        }
      }

      final next = (json['next_after_id'] as num?)?.toInt();
      onProgress?.call(table, await db.count(table));
      if (next == null) return maxUpdatedAt;
      if (next <= after) {
        throw ApiException(Mg.invalidCursor);
      }
      after = next;
      if (persistCursor) await settings.setCursor(table, after);
    }
  }
}
