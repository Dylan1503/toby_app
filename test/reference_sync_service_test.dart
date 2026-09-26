import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/api_client.dart';
import 'package:toby_app/services/reference_sync_service.dart';
import 'package:toby_app/services/settings_store.dart';

List<Map<String, Object?>> mpiandryRows(int n) => List.generate(
      n,
      (i) => {
        'id_mpiandry': i + 1,
        'num_carte': '1/${100 + i}',
        'nom': 'Nom$i',
        'prenom': 'P$i',
        'num_sinoda': 1,
        'verrouiller': 1,
      },
    );

List<Map<String, Object?>> fiangonanaRows(int n) => List.generate(
      n,
      (i) => {
        'id_fiangonana': i + 1,
        'num_sinoda': 1,
        'nom': 'Eglise$i',
        'nom_fiangonana': 'E$i',
      },
    );

http.Response jsonOk(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Imite la pagination par curseur `after_id` de l'API Laravel.
http.Response page(
  http.Request req,
  List<Map<String, Object?>> all,
  String idKey,
) {
  final after = int.parse(req.url.queryParameters['after_id'] ?? '0');
  final limit = int.parse(req.url.queryParameters['limit'] ?? '2000');
  final rows = all.where((r) => (r[idKey] as int) > after).take(limit).toList();
  return jsonOk({
    'data': rows,
    'next_after_id': rows.length == limit ? rows.last[idKey] : null,
  });
}

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late SettingsStore settings;
  late List<http.Request> requests;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsStore(await SharedPreferences.getInstance());
    db = DatabaseHelper(path: inMemoryDatabasePath);
    requests = [];
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  ReferenceSyncService serviceFor(
    http.Response Function(http.Request req) handler,
  ) {
    final client = MockClient((req) async {
      requests.add(req);
      if (req.headers['X-API-Key'] != 'k') {
        return http.Response('{"message":"Unauthorized"}', 401);
      }
      return handler(req);
    });
    final api = ApiClient(
      client: client,
      baseUrl: 'http://test/api/mobile',
      apiKey: 'k',
      retryDelays: List.filled(3, Duration.zero),
    );
    return ReferenceSyncService(api: api, db: db, settings: settings);
  }

  final mpiandry = mpiandryRows(1200);
  final fiangonana = fiangonanaRows(30);

  http.Response healthy(http.Request req) {
    final path = req.url.path;
    if (path.endsWith('/toby')) {
      return jsonOk({
        'data': [
          {'id_toby': 4, 'nom': 'Toby A', 'num_sinoda': 19, 'nom_sinoda': 'S'},
        ],
      });
    }
    if (path.endsWith('/mpiandry')) return page(req, mpiandry, 'id_mpiandry');
    return page(req, fiangonana, 'id_fiangonana');
  }

  test('liste des Toby', () async {
    final tobys = await serviceFor(healthy).fetchTobyList();
    expect(tobys.single.id, 4);
    expect(tobys.single.numSinoda, 19);
  });

  test('télécharge toutes les pages et marque les données prêtes', () async {
    final progress = <int>[];
    await serviceFor(healthy).downloadReference(
      onProgress: (table, n) {
        if (table == 'mpiandry') progress.add(n);
      },
    );

    expect(await db.count('mpiandry'), 1200);
    expect(await db.count('fiangonana'), 30);
    expect(settings.referenceReady, isTrue);
    expect(progress.last, 1200);
    // 1200 lignes / pages de 500 = 3 requêtes mpiandry, 1 fiangonana
    expect(requests.where((r) => r.url.path.endsWith('/mpiandry')).length, 3);
    expect(requests.every((r) => r.url.queryParameters['limit'] == '500'),
        isTrue);
  });

  test('nouvelle tentative après une erreur 500 passagère', () async {
    var failed = false;
    await serviceFor((req) {
      if (!failed) {
        failed = true;
        return http.Response('boom', 500);
      }
      return healthy(req);
    }).downloadReference();

    expect(await db.count('mpiandry'), 1200);
    expect(settings.referenceReady, isTrue);
  });

  test('401 : aucune nouvelle tentative, données non prêtes', () async {
    final client = MockClient((req) async {
      requests.add(req);
      return http.Response('{"message":"Unauthorized"}', 401);
    });
    final service = ReferenceSyncService(
      api: ApiClient(
        client: client,
        baseUrl: 'http://test/api/mobile',
        apiKey: 'mauvaise',
        retryDelays: List.filled(3, Duration.zero),
      ),
      db: db,
      settings: settings,
    );

    await expectLater(
      service.downloadReference(),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 401)),
    );
    expect(requests.length, 1);
    expect(settings.referenceReady, isFalse);
  });

  test('reprise : repart du dernier curseur après un échec', () async {
    var mpiandryCalls = 0;
    final broken = serviceFor((req) {
      if (req.url.path.endsWith('/mpiandry') && ++mpiandryCalls >= 2) {
        return http.Response('boom', 500);
      }
      return healthy(req);
    });

    await expectLater(broken.downloadReference(), throwsA(isA<ApiException>()));
    expect(await db.count('mpiandry'), 500);
    expect(settings.cursor('mpiandry'), 500);
    expect(settings.referenceReady, isFalse);

    requests.clear();
    await serviceFor(healthy).downloadReference();

    expect(requests.first.url.queryParameters['after_id'], '500');
    expect(await db.count('mpiandry'), 1200);
    expect(await db.count('fiangonana'), 30);
    expect(settings.referenceReady, isTrue);
  });

  test('rejouer un upsert ne casse pas les lignes qui référencent un mpiandry',
      () async {
    await db.upsertMpiandry(mpiandryRows(3));
    await db.insertLocal('presence_mpiandry', {
      'id_mpiandry': 1,
      'date_entree': '2026-09-26 08:00:00',
    });

    final changed = mpiandryRows(3);
    changed[0]['nom'] = 'Modifie';
    await db.upsertMpiandry(changed);

    final database = await db.database;
    final m = await database.query('mpiandry', where: 'id_mpiandry = 1');
    expect(m.single['nom'], 'Modifie');
    expect(await database.query('presence_mpiandry'), hasLength(1));
    expect(await db.count('mpiandry'), 3);
  });
}
