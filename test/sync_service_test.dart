import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/api_client.dart';
import 'package:toby_app/services/settings_store.dart';
import 'package:toby_app/services/sync_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late SettingsStore settings;
  late List<Map<String, dynamic>> receivedBodies;

  setUp(() async {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    SharedPreferences.setMockInitialValues({'id_toby': 4});
    settings = SettingsStore(await SharedPreferences.getInstance());
    receivedBodies = [];
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/100', 'nom': 'Rakoto', 'verrouiller': 1},
    ]);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  SyncService serviceFor(
    http.Response Function(Map<String, dynamic> body) handler, {
    DateTime Function()? clock,
  }) {
    final client = MockClient((req) async {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      receivedBodies.add(body);
      return handler(body);
    });
    return SyncService(
      api: ApiClient(
        client: client,
        baseUrl: 'http://test/api/mobile',
        apiKey: 'k',
        retryDelays: List.filled(3, Duration.zero),
      ),
      db: db,
      settings: settings,
      clock: clock,
    );
  }

  http.Response ok() => http.Response('{"accepted":{}}', 200,
      headers: {'content-type': 'application/json'});

  test('rien à envoyer : aucun appel, aucune ligne d\'historique', () async {
    final service = serviceFor((_) => ok());
    expect(await service.countPending(), 0);
    expect(await service.push(), 0);
    expect(receivedBodies, isEmpty);
    expect(await service.history(), isEmpty);
  });

  test('envoie les lignes en attente et les marque synchronisées', () async {
    await db.insertLocal('malade', {'nom': 'Rabe', 'date_entree': '2026-09-28'});
    await db.insertLocal('bien_permanent', {'nom': 'Chapelle'});
    final presenceId = await db.insertLocal('presence_mpiandry', {
      'id_mpiandry': 1,
      'date_entree': '2026-09-28T08:00:00.000Z',
    });

    final service = serviceFor((_) => ok());
    expect(await service.countPending(), 3);
    final sent = await service.push();
    expect(sent, 3);

    expect(await db.unsynced('malade'), isEmpty);
    expect(await db.unsynced('bien_permanent'), isEmpty);
    expect(await db.unsynced('presence_mpiandry'), isEmpty);
    expect(await service.countPending(), 0);

    // aucune colonne locale (id, is_synced) envoyée au serveur
    final body = receivedBodies.single;
    expect(body['id_toby'], 4);
    final malade = (body['malade'] as List).single as Map;
    expect(malade.containsKey('id_malade'), isFalse);
    expect(malade.containsKey('is_synced'), isFalse);
    expect(malade['nom'], 'Rabe');
    final presence = (body['presence_mpiandry'] as List).single as Map;
    expect(presence.containsKey('id_presence'), isFalse);
    expect(presence['id_mpiandry'], 1);

    final row = (await (await db.database)
            .query('presence_mpiandry', where: 'id_presence = ?', whereArgs: [presenceId]))
        .single;
    expect(row['is_synced'], 1);

    final hist = await service.history();
    expect(hist.single['statut'], 'Envoye');
    expect(hist.single['nombre_tentatives'], 1);
    expect(hist.single['date_envoi_serveur'], isNotNull);
  });

  test('présence de formation : envoyée avec le formation_uuid, pas l\'id local',
      () async {
    final formationId = await db.insertLocal('formation', {
      'titre': 'Session',
      'date_debut': '2026-09-28',
      'date_fin': '2026-09-28',
    });
    final formationUuid = (await (await db.database)
            .query('formation', where: 'id_formation = ?', whereArgs: [formationId]))
        .single['uuid'];
    await db.insertLocal('presence_formation', {
      'id_mpiandry': 1,
      'id_formation': formationId,
      'date': '2026-09-28',
    });

    final service = serviceFor((_) => ok());
    await service.push();

    final body = receivedBodies.single;
    final pf = (body['presence_formation'] as List).single as Map;
    expect(pf['formation_uuid'], formationUuid);
    expect(pf.containsKey('id_formation'), isFalse);
    expect(await db.unsynced('presence_formation'), isEmpty);
  });

  test('versement d\'adidy : envoyé avec le type_adidy_uuid, pas l\'id local',
      () async {
    final typeId = await db.insertLocal('type_adidy', {
      'nom': 'Vola',
      'periodicite': 'journalier',
      'cible': 18250,
      'pour': 'mpiandry',
      'actif': 1,
    });
    final typeUuid = (await (await db.database)
            .query('type_adidy', where: 'id_type_adidy = ?', whereArgs: [typeId]))
        .single['uuid'];
    await db.insertLocal('adidy_versement', {
      'id_type_adidy': typeId,
      'id_mpiandry': 1,
      'montant': 50,
      'date': '2026-09-28',
    });

    final service = serviceFor((_) => ok());
    await service.push();

    final body = receivedBodies.single;
    final v = (body['adidy_versement'] as List).single as Map;
    expect(v['type_adidy_uuid'], typeUuid);
    expect(v.containsKey('id_type_adidy'), isFalse);
    expect(v.containsKey('id_versement'), isFalse);
    expect(v['id_mpiandry'], 1);
    expect(await db.unsynced('adidy_versement'), isEmpty);
  });

  test(
      'rentrée financière liée à un malade (loyer) : envoyée avec malade_uuid',
      () async {
    final maladeId =
        await db.insertLocal('malade', {'nom': 'Rakoto', 'date_entree': '2026-06-20'});
    final maladeUuid = (await (await db.database)
            .query('malade', where: 'id_malade = ?', whereArgs: [maladeId]))
        .single['uuid'];
    await db.insertLocal('entree_financiere', {
      'id_malade': maladeId,
      'mois_concerne': '2026-06',
      'montant': 20000,
      'date': '2026-06-25',
    });

    final service = serviceFor((_) => ok());
    await service.push();

    final body = receivedBodies.single;
    final e = (body['entree_financiere'] as List).single as Map;
    expect(e['malade_uuid'], maladeUuid);
    expect(e.containsKey('id_malade'), isFalse);
    expect(e.containsKey('id_entree'), isFalse);
    expect(e['mois_concerne'], '2026-06');
  });

  test('rentrée financière libre (fidirana) : pas de malade_uuid', () async {
    await db.insertLocal('entree_financiere', {
      'montant': 50000,
      'date': '2026-09-28',
      'nom': 'Rabe Paul',
      'motif': 'Cotisation',
    });

    final service = serviceFor((_) => ok());
    await service.push();

    final body = receivedBodies.single;
    final e = (body['entree_financiere'] as List).single as Map;
    expect(e['malade_uuid'], isNull);
    expect(e['versement_uuid'], isNull);
    expect(e['nom'], 'Rabe Paul');
    expect(e['motif'], 'Cotisation');
  });

  test('rentrée d\'un adidy en argent : envoyée avec versement_uuid', () async {
    final typeId = await db.insertLocal('type_adidy', {
      'nom': 'Vola',
      'periodicite': 'annuel',
      'cible': 1000,
      'pour': 'mpiandry',
      'actif': 1,
      'est_argent': 1,
    });
    final versementId = await db.insertLocal('adidy_versement', {
      'id_type_adidy': typeId,
      'id_mpiandry': 1,
      'montant': 500,
      'date': '2026-09-28',
    });
    final versementUuid = (await (await db.database).query('adidy_versement',
            where: 'id_versement = ?', whereArgs: [versementId]))
        .single['uuid'];
    await db.insertLocal('entree_financiere', {
      'id_versement': versementId,
      'montant': 500,
      'date': '2026-09-28',
    });

    final service = serviceFor((_) => ok());
    await service.push();

    final body = receivedBodies.single;
    final e = (body['entree_financiere'] as List).single as Map;
    expect(e['versement_uuid'], versementUuid);
    expect(e.containsKey('id_versement'), isFalse);
    final t = (body['type_adidy'] as List).single as Map;
    expect(t['est_argent'], 1);
  });

  test('échec : rien n\'est marqué synchronisé, l\'historique garde l\'échec',
      () async {
    await db.insertLocal('malade', {'nom': 'Rabe', 'date_entree': '2026-09-28'});
    final service =
        serviceFor((_) => http.Response('boom', 500), clock: () => DateTime(2026, 9, 28, 10));

    await expectLater(service.push(), throwsA(isA<ApiException>()));

    expect(await db.unsynced('malade'), hasLength(1));
    final hist = await service.history();
    expect(hist.single['statut'], 'Echec');
    expect(hist.single['date_envoi_serveur'], isNull);
    expect(hist.single['nombre_tentatives'], 1);
  });

  test('réessayer après un échec incrémente la même tentative, jusqu\'au succès',
      () async {
    await db.insertLocal('malade', {'nom': 'Rabe', 'date_entree': '2026-09-28'});
    var fail = true;
    final service = serviceFor((_) => fail ? http.Response('boom', 500) : ok());

    await expectLater(service.push(), throwsA(isA<ApiException>()));
    expect((await service.history()).single['nombre_tentatives'], 1);

    fail = false;
    final sent = await service.push();
    expect(sent, 1);

    final hist = await service.history();
    expect(hist, hasLength(1)); // même tentative, pas une nouvelle ligne
    expect(hist.single['statut'], 'Envoye');
    expect(hist.single['nombre_tentatives'], 2);
  });

  test('une synchro réussie après une échouée ouvre une nouvelle tentative',
      () async {
    await db.insertLocal('malade', {'nom': 'A', 'date_entree': '2026-09-28'});
    final failing = serviceFor((_) => http.Response('boom', 500));
    await expectLater(failing.push(), throwsA(isA<ApiException>()));

    // l'utilisateur corrige (ex. reconnecte le réseau) puis réessaie : même
    // tentative, incrémentée
    final ok1 = serviceFor((_) => ok());
    await ok1.push();
    expect((await failing.history()).single['statut'], 'Envoye');

    // une donnée saisie plus tard forme une tentative distincte
    await db.insertLocal('malade', {'nom': 'B', 'date_entree': '2026-09-29'});
    await ok1.push();
    final hist = await failing.history();
    expect(hist, hasLength(2));
    expect(hist.every((h) => h['statut'] == 'Envoye'), isTrue);
  });

  test('une ligne remise à envoyer (markDirty) est renvoyée', () async {
    await db.insertLocal('malade', {'nom': 'Rabe', 'date_entree': '2026-09-28'});
    final service = serviceFor((_) => ok());
    await service.push();
    expect(await service.countPending(), 0);

    final uuid =
        (await (await db.database).query('malade')).single['uuid'] as String;
    await db.markDirty('malade', uuid);

    expect(await service.countPending(), 1);
    expect(await service.push(), 1);
    expect(await service.countPending(), 0);
  });
}
