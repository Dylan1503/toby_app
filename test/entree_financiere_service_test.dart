import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/entree_financiere_service.dart';
import 'package:toby_app/services/financement_config_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseHelper db;
  late FinancementConfigService config;
  late EntreeFinanciereService service;
  late MaladeService malades;
  final now = DateTime(2026, 9, 26);

  setUp(() {
    db = DatabaseHelper(path: inMemoryDatabasePath);
    config = FinancementConfigService(db);
    service = EntreeFinanciereService(db, config: config, clock: () => now);
    malades = MaladeService(db, clock: () => now);
  });

  tearDown(() async => (await db.database).close());

  Future<Malade> malade({DateTime? entree, DateTime? sortie}) async {
    var m = await malades.create(
      nom: 'Rakoto Jean',
      dateEntree: entree ?? DateTime(2026, 6, 20),
    );
    if (sortie != null) {
      await malades.recordSortie(m, sortie);
      m = (await malades.find(m.id))!;
    }
    return m;
  }

  group('loyer : suivi sur la durée du séjour', () {
    test('les mois attendus vont de l\'arrivée à aujourd\'hui, malade encore présent',
        () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(entree: DateTime(2026, 6, 20)); // encore présent

      final loyer = (await service.progressForMalade(m)).loyer!;
      // juin à septembre (aujourd'hui = 26/09/2026), pas toute l'année
      expect(loyer.moisAttendus, ['2026-06', '2026-07', '2026-08', '2026-09']);
      expect(loyer.monthsDone, 0);
      expect(loyer.atteint, isFalse);
    });

    test('les mois attendus s\'arrêtent à la sortie, pas à aujourd\'hui',
        () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(
        entree: DateTime(2026, 6, 20),
        sortie: DateTime(2026, 8, 5),
      );

      final loyer = (await service.progressForMalade(m)).loyer!;
      expect(loyer.moisAttendus, ['2026-06', '2026-07', '2026-08']);
    });

    test('un versement de retard (payé en septembre pour juillet) compte pour juillet',
        () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(entree: DateTime(2026, 6, 20));
      await service.recordLoyer(
        malade: m,
        montant: 20000,
        date: DateTime(2026, 9, 10), // payé en septembre...
        moisConcerne: '2026-07', // ...pour juillet
      );

      final loyer = (await service.progressForMalade(m)).loyer!;
      expect(loyer.parMois, {'2026-07': 20000.0});
      expect(loyer.monthsDone, 1);
    });

    test('atteint seulement quand tous les mois du séjour sont payés', () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(
        entree: DateTime(2026, 6, 20),
        sortie: DateTime(2026, 7, 31),
      ); // 2 mois : juin, juillet
      await service.recordLoyer(malade: m, montant: 20000, moisConcerne: '2026-06');
      expect((await service.progressForMalade(m)).loyer!.atteint, isFalse);

      await service.recordLoyer(malade: m, montant: 20000, moisConcerne: '2026-07');
      expect((await service.progressForMalade(m)).loyer!.atteint, isTrue);
    });

    test('mois concerné doit tomber dans le séjour', () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(
        entree: DateTime(2026, 6, 20),
        sortie: DateTime(2026, 7, 31),
      );
      await expectLater(
        service.recordLoyer(
          malade: m,
          montant: 20000,
          moisConcerne: '2026-09', // après la sortie
        ),
        throwsA(isA<ScanException>()),
      );
    });

    test('montant anormalement élevé (faute de frappe) : refusé', () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(entree: DateTime(2026, 6, 20));
      await expectLater(
        service.recordLoyer(malade: m, montant: 400000, moisConcerne: '2026-06'),
        throwsA(isA<ScanException>()),
      );
    });

    test('jusqu\'au double du loyer configuré : accepté (avance, pourboire...)',
        () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(entree: DateTime(2026, 6, 20));
      await service.recordLoyer(malade: m, montant: 40000, moisConcerne: '2026-06');

      expect((await service.progressForMalade(m)).loyer!.parMois['2026-06'], 40000);
    });

    test(
        'un versement reste possible après la sortie, pour régulariser un mois du séjour',
        () async {
      await config.save(montantLoyerMensuel: 20000);
      final m = await malade(
        entree: DateTime(2026, 6, 20),
        sortie: DateTime(2026, 7, 31),
      );
      // juillet fait partie du séjour : réglable même après coup
      await service.recordLoyer(malade: m, montant: 20000, moisConcerne: '2026-07');
      expect((await service.progressForMalade(m)).loyer!.parMois['2026-07'], 20000);
    });

    test('pas de loyer suivi si ce Toby n\'en fait pas payer', () async {
      final m = await malade();
      expect((await service.progressForMalade(m)).loyer, isNull);
    });
  });

  group('droit d\'admission : une seule fois, pas de mois', () {
    test('simple total, pas de détail par mois', () async {
      await config.save(montantDroitAdmission: 5000);
      final m = await malade();
      await service.recordDroitAdmission(malade: m, montant: 5000);

      final droit = (await service.progressForMalade(m)).droit!;
      expect(droit.total, 5000);
      expect(droit.atteint, isTrue);
    });

    test('pas mélangé avec le loyer du même malade', () async {
      await config.save(montantLoyerMensuel: 1, montantDroitAdmission: 5000);
      final m = await malade();
      await service.recordLoyer(malade: m, montant: 1, moisConcerne: '2026-06');
      await service.recordDroitAdmission(malade: m, montant: 5000);

      final info = await service.progressForMalade(m);
      expect(info.droit!.total, 5000);
      expect(info.loyer!.parMois, {'2026-06': 1.0});
    });

    test('pas de droit suivi si ce Toby n\'en fait pas payer', () async {
      final m = await malade();
      expect((await service.progressForMalade(m)).droit, isNull);
    });
  });

  group('fidirana : pas liée à un malade', () {
    test('enregistre montant, date, motif et qui a donné (facultatifs)', () async {
      await service.recordFidirana(
        montant: 100000,
        nom: '  Rabe Paul ',
        motif: ' Cotisation ',
      );

      final rows = await service.listFidirana();
      expect(rows, hasLength(1));
      expect(rows.single['montant'], 100000);
      expect(rows.single['nom'], 'Rabe Paul');
      expect(rows.single['motif'], 'Cotisation');
      expect(rows.single['id_malade'], isNull);
    });

    test('ne mélange pas les versements liés à un malade', () async {
      await config.save(montantLoyerMensuel: 1);
      final m = await malade();
      await service.recordLoyer(malade: m, montant: 1, moisConcerne: '2026-06');
      await service.recordFidirana(montant: 50);

      expect(await service.listFidirana(), hasLength(1));
    });

    test('montant <= 0 ou date dans le futur : refusé', () async {
      await expectLater(
        service.recordFidirana(montant: 0),
        throwsA(isA<ScanException>()),
      );
      await expectLater(
        service.recordFidirana(montant: 10, date: DateTime(2026, 9, 27)),
        throwsA(isA<ScanException>()),
      );
    });
  });

  test('un versement est à synchroniser', () async {
    await service.recordFidirana(montant: 50);
    expect(await db.unsynced('entree_financiere'), hasLength(1));
  });
}
