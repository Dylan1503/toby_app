import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/api_client.dart';
import 'package:toby_app/services/restore_service.dart';
import 'package:toby_app/services/settings_store.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late SettingsStore settings;

  setUp(() async {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    SharedPreferences.setMockInitialValues({'id_toby': 4});
    settings = SettingsStore(await SharedPreferences.getInstance());
  });

  tearDown(() async => (await db.database).close());

  RestoreService serviceFor(Map<String, dynamic> body) {
    final client = MockClient((req) async {
      return http.Response(jsonEncode(body), 200,
          headers: {'content-type': 'application/json'});
    });
    return RestoreService(
      api: ApiClient(client: client, baseUrl: 'http://test/api/mobile', apiKey: 'k'),
      db: db,
      settings: settings,
    );
  }

  Map<String, dynamic> emptyBody() => {
        for (final t in [
          'malade',
          'formation',
          'bien_permanent',
          'bien_non_permanent',
          'presence_mpiandry',
          'presence_formation',
          'toby_tantara',
          'birao',
          'dirigeant_toby',
          'type_adidy',
          'adidy_versement',
          'depense',
          'entree_financiere',
          'financement_config',
        ])
          t: <Map<String, Object?>>[],
      };

  test('table indépendante : insère une ligne absente localement', () async {
    final body = emptyBody();
    body['malade'] = [
      {'uuid': 'u1', 'nom': 'Rakoto', 'date_entree': '2026-06-20'},
    ];
    final count = await serviceFor(body).restore();

    final rows = await (await db.database).query('malade');
    expect(rows, hasLength(1));
    expect(rows.single['nom'], 'Rakoto');
    expect(rows.single['is_synced'], 1);
    expect(count, 1);
  });

  test('idempotent : relancer ne duplique pas une ligne déjà là', () async {
    final body = emptyBody();
    body['malade'] = [
      {'uuid': 'u1', 'nom': 'Rakoto', 'date_entree': '2026-06-20'},
    ];
    final service = serviceFor(body);
    await service.restore();
    await service.restore();

    final rows = await (await db.database).query('malade');
    expect(rows, hasLength(1));
  });

  test('birao : retrouvé par poste (pas par uuid, déjà pré-rempli localement)',
      () async {
    final existing =
        await (await db.database).query('birao', where: "poste = 'filoha'");
    final localUuid = existing.single['uuid'];

    final body = emptyBody();
    body['birao'] = [
      {
        'uuid': 'server-uuid',
        'poste': 'filoha',
        'anarana': 'Rabe',
        'mpitandrina': 1,
        'mpiandry': 0,
      },
    ];
    await serviceFor(body).restore();

    final rows =
        await (await db.database).query('birao', where: "poste = 'filoha'");
    expect(rows, hasLength(1)); // pas de doublon malgré le poste déjà présent
    expect(rows.single['anarana'], 'Rabe');
    // adopte l'uuid du serveur, sinon un futur envoi créerait un doublon
    // côté serveur au lieu de mettre à jour la même ligne.
    expect(rows.single['uuid'], 'server-uuid');
    expect(rows.single['uuid'], isNot(localUuid));
  });

  test('presence_formation : formation_uuid résolu vers le nouvel id local',
      () async {
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/100', 'nom': 'Rakoto', 'verrouiller': 1},
    ]);
    final body = emptyBody();
    body['formation'] = [
      {
        'uuid': 'f-uuid',
        'titre': 'Session',
        'date_debut': '2026-09-01',
        'date_fin': '2026-09-03',
      },
    ];
    body['presence_formation'] = [
      {
        'uuid': 'p-uuid',
        'formation_uuid': 'f-uuid',
        'id_mpiandry': 1,
        'date': '2026-09-02',
      },
    ];
    await serviceFor(body).restore();

    final formations = await (await db.database).query('formation');
    final idFormation = formations.single['id_formation'];
    final presences = await (await db.database).query('presence_formation');
    expect(presences.single['id_formation'], idFormation);
    expect(presences.single['id_mpiandry'], 1);
  });

  test(
      'presence_formation : formation pas (encore) restaurée, la ligne est ignorée',
      () async {
    final body = emptyBody();
    body['presence_formation'] = [
      {
        'uuid': 'p-uuid',
        'formation_uuid': 'inconnue',
        'id_mpiandry': 1,
        'date': '2026-09-02',
      },
    ];
    await serviceFor(body).restore();
    expect(await (await db.database).query('presence_formation'), isEmpty);
  });

  test('adidy_versement : type_adidy_uuid résolu vers le nouvel id local',
      () async {
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/100', 'nom': 'Rakoto', 'verrouiller': 1},
    ]);
    final body = emptyBody();
    body['type_adidy'] = [
      {
        'uuid': 't-uuid',
        'nom': 'Vola',
        'periodicite': 'mensuel',
        'cible': 1000,
        'cible_repetee': 0,
        'pour': 'mpiandry',
        'actif': 1,
      },
    ];
    body['adidy_versement'] = [
      {
        'uuid': 'v-uuid',
        'type_adidy_uuid': 't-uuid',
        'id_mpiandry': 1,
        'montant': 500,
        'date': '2026-09-02',
      },
    ];
    await serviceFor(body).restore();

    final types = await (await db.database).query('type_adidy');
    final idType = types.single['id_type_adidy'];
    final versements = await (await db.database).query('adidy_versement');
    expect(versements.single['id_type_adidy'], idType);
    expect(versements.single['montant'], 500);
  });

  test('entree_financiere : malade_uuid résolu, nullable pour une rentrée libre',
      () async {
    final body = emptyBody();
    body['malade'] = [
      {'uuid': 'm-uuid', 'nom': 'Rakoto', 'date_entree': '2026-06-20'},
    ];
    body['entree_financiere'] = [
      {
        'uuid': 'e1',
        'malade_uuid': 'm-uuid',
        'mois_concerne': '2026-06',
        'montant': 20000,
        'date': '2026-06-25',
      },
      {
        'uuid': 'e2',
        'malade_uuid': null,
        'nom': 'Rabe Paul',
        'motif': 'Don',
        'montant': 50000,
        'date': '2026-09-01',
      },
    ];
    await serviceFor(body).restore();

    final malades = await (await db.database).query('malade');
    final idMalade = malades.single['id_malade'];
    final entrees =
        await (await db.database).query('entree_financiere', orderBy: 'uuid');
    expect(entrees[0]['id_malade'], idMalade);
    expect(entrees[1]['id_malade'], isNull);
    expect(entrees[1]['nom'], 'Rabe Paul');
  });

  test('entree_financiere : versement_uuid résolu vers le nouvel id local',
      () async {
    await db.upsertMpiandry([
      {'id_mpiandry': 1, 'num_carte': '1/100', 'nom': 'Rakoto', 'verrouiller': 1},
    ]);
    final body = emptyBody();
    body['type_adidy'] = [
      {
        'uuid': 't-uuid',
        'nom': 'Vola',
        'periodicite': 'annuel',
        'cible': 1000,
        'cible_repetee': 0,
        'est_argent': 1,
        'pour': 'mpiandry',
        'actif': 1,
      },
    ];
    body['adidy_versement'] = [
      {
        'uuid': 'v-uuid',
        'type_adidy_uuid': 't-uuid',
        'id_mpiandry': 1,
        'montant': 500,
        'date': '2026-09-02',
      },
    ];
    body['entree_financiere'] = [
      {
        'uuid': 'e-adidy',
        'malade_uuid': null,
        'versement_uuid': 'v-uuid',
        'montant': 500,
        'date': '2026-09-02',
      },
      {
        // versement absent du serveur : la rentrée reste, sans lien.
        'uuid': 'e-orpheline',
        'malade_uuid': null,
        'versement_uuid': 'inconnu',
        'montant': 200,
        'date': '2026-09-03',
      },
    ];
    await serviceFor(body).restore();

    final database = await db.database;
    expect((await database.query('type_adidy')).single['est_argent'], 1);
    final idVersement =
        (await database.query('adidy_versement')).single['id_versement'];
    final entrees = await database.query('entree_financiere', orderBy: 'uuid');
    expect(entrees[0]['uuid'], 'e-adidy');
    expect(entrees[0]['id_versement'], idVersement);
    expect(entrees[1]['id_versement'], isNull);
    expect(entrees[1]['montant'], 200);
  });

  test('aucun id_toby configuré : ne fait rien, pas d\'appel réseau', () async {
    SharedPreferences.setMockInitialValues({});
    final noToby = SettingsStore(await SharedPreferences.getInstance());
    var called = false;
    final client = MockClient((req) async {
      called = true;
      return http.Response('{}', 200);
    });
    final service = RestoreService(
      api: ApiClient(client: client, baseUrl: 'http://test/api/mobile', apiKey: 'k'),
      db: db,
      settings: noToby,
    );
    final count = await service.restore();
    expect(count, 0);
    expect(called, isFalse);
  });

  // Laravel sérialise les colonnes DECIMAL en chaînes JSON ("1000.00", pas
  // 1000) — vérifié en direct sur le vrai serveur le 2026-10-08. Les tests
  // ci-dessus utilisent des nombres Dart ; celui-ci reproduit la vraie forme
  // pour vérifier que l'affinité REAL de SQLite les convertit bien à
  // l'insertion (sinon une lecture ultérieure via `as num` lèverait).
  test('un montant renvoyé en chaîne ("1000.00") reste lisible comme un nombre',
      () async {
    final body = emptyBody();
    body['depense'] = [
      {'uuid': 'd1', 'montant': '1000.00', 'motif': 'Test', 'date': '2026-10-08'},
    ];
    await serviceFor(body).restore();

    final rows = await (await db.database).query('depense');
    final montant = rows.single['montant'];
    expect(montant, isA<num>());
    expect((montant as num).toDouble(), 1000.0);
  });
}
