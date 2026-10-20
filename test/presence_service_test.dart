import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late PresenceService service;

  setUp(() async {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    service = PresenceService(db);
    await db.upsertMpiandry([
      {
        'id_mpiandry': 1,
        'num_carte': '1/100',
        'nom': 'Rakoto',
        'prenom': 'Jean',
        'nom_fiangonana': 'Ilafy',
        'num_sinoda': 1,
        'verrouiller': 1,
      },
      {
        'id_mpiandry': 2,
        'num_carte': '1/101',
        'nom': 'Rabe',
        'prenom': 'Paul',
        'num_sinoda': 1,
        'verrouiller': 0,
      },
    ]);
  });

  // sqflite met en cache les bases par chemin : sans fermeture, la base en
  // mémoire serait partagée d'un test à l'autre.
  tearDown(() async => (await db.database).close());

  test('numéro inconnu : erreur, rien de créé', () async {
    await expectLater(
      service.lookup('9/999'),
      throwsA(isA<ScanException>()
          .having((e) => e.message, 'message', Mg.mpiandryUnknown)),
    );
    expect(await service.currentlyPresent(), isEmpty);
  });

  test('mpiandry non verrouillé : scannable quand même', () async {
    final scan = await service.lookup('1/101');
    expect(scan.fullName, 'Rabe Paul');
    expect(scan.isPresent, isFalse);
  });

  test('premier scan = entrée, second scan = sortie sur le même enregistrement',
      () async {
    var scan = await service.lookup('1/100');
    expect(scan.isPresent, isFalse);
    expect(scan.fullName, 'Rakoto Jean');

    await service.checkIn(scan, now: DateTime.utc(2026, 9, 26, 8));
    scan = await service.lookup('1/100');
    expect(scan.isPresent, isTrue);
    expect(scan.presentSince, DateTime.utc(2026, 9, 26, 8).toLocal());
    expect(await service.currentlyPresent(), hasLength(1));

    await service.checkOut(scan, now: DateTime.utc(2026, 9, 27, 17));
    final rows = await (await db.database).query('presence_mpiandry');
    expect(rows, hasLength(1)); // même enregistrement, séjour sur plusieurs jours
    expect(rows.single['date_entree'], '2026-09-26T08:00:00.000Z');
    expect(rows.single['date_sortie'], '2026-09-27T17:00:00.000Z');
    expect(await service.currentlyPresent(), isEmpty);

    // un nouveau scan après la sortie ouvre un nouveau séjour
    scan = await service.lookup('1/100');
    expect(scan.isPresent, isFalse);
    await service.checkIn(scan);
    expect(await (await db.database).query('presence_mpiandry'), hasLength(2));
  });

  test('double entrée refusée', () async {
    final scan = await service.lookup('1/100');
    await service.checkIn(scan);
    await expectLater(service.checkIn(scan), throwsA(isA<ScanException>()));
    expect(await (await db.database).query('presence_mpiandry'), hasLength(1));
  });

  test('la fiangonana du mpiandry est incluse (présents et historique)',
      () async {
    await service.checkIn(await service.lookup('1/100')); // Rakoto, Ilafy
    await service.checkIn(await service.lookup('1/101')); // Rabe, sans fiangonana

    final present = await service.currentlyPresent();
    expect(
      present.firstWhere((r) => r['nom'] == 'Rakoto')['nom_fiangonana'],
      'Ilafy',
    );
    expect(
      present.firstWhere((r) => r['nom'] == 'Rabe')['nom_fiangonana'],
      isNull,
    );

    final stays = await service.history();
    expect(
      stays.firstWhere((s) => s.fullName == 'Rakoto Jean').nomFiangonana,
      'Ilafy',
    );
    expect(
      stays.firstWhere((s) => s.fullName == 'Rabe Paul').nomFiangonana,
      '', // colonne nulle en base → chaîne vide, jamais null côté app
    );
  });

  test('double sortie refusée', () async {
    await service.checkIn(await service.lookup('1/100'));
    final scan = await service.lookup('1/100');
    await service.checkOut(scan);
    await expectLater(service.checkOut(scan), throwsA(isA<ScanException>()));
  });

  group('historique par groupes', () {
    // Le scénario d'un Toby : deux mpiandry (A, B) du 26 au 28 ; E arrive le 27
    // alors qu'ils sont encore là ; C et D les remplacent le 28 ; A revient le
    // 30 et est encore là. Dates en heure locale, comme l'affichage.
    Future<void> stay(String carte, DateTime entree, [DateTime? sortie]) async {
      var scan = await service.lookup(carte);
      await service.checkIn(scan, now: entree);
      if (sortie != null) {
        scan = await service.lookup(carte);
        await service.checkOut(scan, now: sortie);
      }
    }

    Future<void> seed() async {
      await db.upsertMpiandry([
        for (final (id, carte, nom) in [
          (3, '1/102', 'Rasoa'),
          (4, '1/103', 'Rabe'),
          (5, '1/104', 'Rivo'),
          (6, '1/105', 'Hery'),
        ])
          {
            'id_mpiandry': id,
            'num_carte': carte,
            'nom': nom,
            'prenom': 'X',
            'verrouiller': 1,
          },
      ]);
      await stay('1/100', DateTime(2026, 9, 26, 8), DateTime(2026, 9, 28, 17)); // A
      await stay('1/102', DateTime(2026, 9, 26, 8, 30), DateTime(2026, 9, 28, 17, 30)); // B
      await stay('1/103', DateTime(2026, 9, 27, 10), DateTime(2026, 9, 29, 9)); // E
      await stay('1/104', DateTime(2026, 9, 28, 18), DateTime(2026, 9, 30, 9)); // C
      await stay('1/105', DateTime(2026, 9, 28, 18, 10), DateTime(2026, 9, 30, 9, 5)); // D
      await stay('1/100', DateTime(2026, 9, 30, 7)); // A revient, encore là
    }

    test('arrivés ensemble et repartis ensemble : un seul groupe « 26 → 28 »',
        () async {
      await seed();
      final g = (await service.historyGroups()).last;
      expect(g.entryDay, '2026-09-26');
      expect(g.exitDay, '2026-09-28');
      expect(g.members.map((m) => m.fullName), ['Rakoto Jean', 'Rasoa X']);
    });

    test('un arrivant pendant le séjour des autres a son propre groupe',
        () async {
      await seed();
      final groups = await service.historyGroups();
      final e = groups.singleWhere((g) => g.entryDay == '2026-09-27');
      expect(e.exitDay, '2026-09-29');
      expect(e.members.map((m) => m.fullName), ['Rabe X']);
    });

    test('les remplaçants forment le groupe suivant, du plus récent au plus '
        'ancien, et celui qui est encore là a une sortie vide', () async {
      await seed();
      final groups = await service.historyGroups();
      expect(
        groups.map((g) => '${g.entryDay} → ${g.exitDay ?? '...'}'),
        [
          '2026-09-30 → ...', // A est revenu, encore là
          '2026-09-28 → 2026-09-30', // C et D remplacent A et B
          '2026-09-27 → 2026-09-29', // E, arrivé pendant le séjour de A et B
          '2026-09-26 → 2026-09-28', // A et B
        ],
      );
      expect(groups.first.isOngoing, isTrue);
      expect(groups[1].members.map((m) => m.fullName), ['Rivo X', 'Hery X']);
    });

    test('même jour d\'arrivée mais départs différents : deux groupes',
        () async {
      await db.upsertMpiandry([
        {'id_mpiandry': 3, 'num_carte': '1/102', 'nom': 'Rasoa', 'prenom': 'X', 'verrouiller': 1},
      ]);
      await stay('1/100', DateTime(2026, 9, 26, 8), DateTime(2026, 9, 27, 17));
      await stay('1/102', DateTime(2026, 9, 26, 9), DateTime(2026, 9, 28, 17));
      final groups = await service.historyGroups();
      expect(groups, hasLength(2));
      // à arrivée égale : départ le plus tardif d'abord
      expect(groups.map((g) => g.exitDay), ['2026-09-28', '2026-09-27']);
    });

    test('arrivée et départ le même jour : un groupe d\'un seul jour',
        () async {
      await stay('1/100', DateTime(2026, 9, 26, 8), DateTime(2026, 9, 26, 17));
      final g = (await service.historyGroups()).single;
      expect(g.entryDay, g.exitDay);
    });

    test('aucun séjour : historique vide', () async {
      expect(await service.historyGroups(), isEmpty);
    });
  });

  test('entrée et sortie sont marquées à synchroniser avec un uuid', () async {
    await service.checkIn(await service.lookup('1/100'));
    final scan = await service.lookup('1/100');
    await service.checkOut(scan);

    final row = (await (await db.database).query('presence_mpiandry')).single;
    expect(row['is_synced'], 0);
    expect((row['uuid'] as String).length, 36);

    await db.markSynced('presence_mpiandry', [row['uuid'] as String]);
    expect((await db.unsynced('presence_mpiandry')), isEmpty);
  });
}
