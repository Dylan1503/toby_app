import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/screens/biens_screen.dart';
import 'package:toby_app/screens/formations_screen.dart';
import 'package:toby_app/screens/home_screen.dart';
import 'package:toby_app/screens/malades_screen.dart';
import 'package:toby_app/screens/presents_screen.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';

import 'support/fakes.dart';

// Les textes attendus viennent de Mg : une correction de traduction ne casse
// donc pas ces tests.

void main() {
  testWidgets('accueil : Toby configuré, tuiles et nombre de présents',
      (tester) async {
    final services = await buildServices(FakePresence([
      {'nom': 'Rakoto', 'prenom': 'Jean'},
      {'nom': 'Rabe', 'prenom': 'Paul'},
    ]));
    await pumpScreen(tester, HomeScreen(services: services));

    expect(find.text('Toby A'), findsOneWidget);
    expect(find.text(Mg.scanCard), findsOneWidget);
    expect(find.text(Mg.presentNow), findsOneWidget);
    expect(find.text('2'), findsOneWidget); // nombre de présents, en grand
    expect(find.text(Mg.trainings), findsOneWidget);
    expect(find.text(Mg.sick), findsOneWidget);
    expect(find.text(Mg.goods), findsOneWidget);
  });

  testWidgets('accueil : le compteur se rafraîchit au retour d\'un écran',
      (tester) async {
    final presence = FakePresence([]);
    final services = await buildServices(presence);
    await pumpScreen(tester, HomeScreen(services: services));
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text(Mg.presentNow));
    await tester.pumpAndSettle();
    expect(find.text(Mg.nonePresent), findsOneWidget);

    // une entrée est enregistrée pendant qu'on est sur l'autre écran
    presence.rows.add({'nom': 'Rakoto', 'prenom': 'Jean'});
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('mpiandry : onglet Tantara, un groupe par séjour',
      (tester) async {
    PresenceStay stay(int id, String name, DateTime in_, [DateTime? out]) =>
        PresenceStay(
          id: id,
          fullName: name,
          numCarte: '1/10$id',
          entree: in_,
          sortie: out,
        );
    final presence = FakePresence([]);
    presence.stays = [
      // A et B arrivent ensemble le 22 et partent ensemble le 25
      stay(1, 'Rakoto Jean', DateTime(2026, 9, 22, 8), DateTime(2026, 9, 25, 17)),
      stay(2, 'Rasoa Marie', DateTime(2026, 9, 22, 9), DateTime(2026, 9, 25, 17, 30)),
      // C arrive le 23, alors qu'ils sont encore là : son propre groupe
      stay(3, 'Rabe Paul', DateTime(2026, 9, 23, 10), DateTime(2026, 9, 26, 9)),
      // D remplace A et B le 25 et est encore là
      stay(4, 'Hery Luc', DateTime(2026, 9, 25, 18)),
    ];
    await pumpScreen(tester, PresentsScreen(presence: presence));
    await tester.tap(find.text(Mg.tabHistory));
    await tester.pumpAndSettle();

    // un titre de dates par groupe, le plus récent en premier
    final titles = [
      '25/09/2026 → ${Mg.stayStill}', // D, encore là
      '23/09/2026 → 26/09/2026', // C, arrivé pendant le séjour de A et B
      '22/09/2026 → 25/09/2026', // A et B
    ];
    for (final t in titles) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    final ys = [for (final t in titles) tester.getTopLeft(find.text(t)).dy];
    expect(ys[0], lessThan(ys[1]));
    expect(ys[1], lessThan(ys[2]));

    // A et B sont listés sous le même titre, avec leurs heures
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text('Rasoa Marie'), findsOneWidget);
    expect(find.text('${Mg.card('1/101')} · 08:00 → 17:00'), findsOneWidget);
    // D n'est pas encore parti
    expect(find.text('${Mg.card('1/104')} · 18:00 → ${Mg.stayStill}'),
        findsOneWidget);
    // plus aucun filtre par dates
    expect(find.byIcon(Icons.calendar_month), findsNothing);
  });

  testWidgets('mpiandry : historique vide', (tester) async {
    final presence = FakePresence([]);
    await pumpScreen(tester, PresentsScreen(presence: presence));
    await tester.tap(find.text(Mg.tabHistory));
    await tester.pumpAndSettle();
    expect(find.text(Mg.historyEmpty), findsOneWidget);
  });

  testWidgets('formations : liste avec « en cours », et état vide',
      (tester) async {
    final empty = await buildServices(FakePresence([]));
    await pumpScreen(tester, FormationsScreen(services: empty));
    expect(find.text(Mg.noTrainings), findsOneWidget);
    expect(find.text(Mg.newTraining), findsOneWidget);

    final filled = await buildServices(
      FakePresence([]),
      formations: FakeFormations([
        const Formation(
          id: 1,
          titre: 'Formation A',
          dateDebut: '2026-09-25',
          dateFin: '2026-09-27',
          presenceCount: 3,
        ),
        const Formation(
          id: 2,
          titre: 'Formation B',
          dateDebut: '2026-01-10',
          dateFin: '2026-01-10',
        ),
      ]),
    );
    // clé distincte : sinon Flutter réutilise l'état (et la liste vide) du premier
    await pumpScreen(tester, FormationsScreen(key: UniqueKey(), services: filled));
    expect(find.text('Formation A'), findsOneWidget);
    expect(
      find.text('${Mg.fromTo('25/09/2026', '27/09/2026')} · ${Mg.attendanceCount(3)}'),
      findsOneWidget,
    );
    expect(
      find.text('${Mg.onDay('10/01/2026')} · ${Mg.attendanceCount(0)}'),
      findsOneWidget,
    );
    // seule la formation du 25 au 27 est en cours le 26/09/2026
    expect(find.text(Mg.ongoing), findsOneWidget);
  });

  testWidgets('malades : filtres présents / sortis / tous', (tester) async {
    final services = await buildServices(
      FakePresence([]),
      malades: FakeMalades(const [
        Malade(id: 1, nom: 'Rakoto Jean', age: 42, dateEntree: '2026-09-20'),
        Malade(
          id: 2,
          nom: 'Rabe Paul',
          dateEntree: '2026-09-01',
          dateSortie: '2026-09-15',
        ),
      ]),
    );
    await pumpScreen(tester, MaladesScreen(services: services));

    // par défaut : seulement ceux qui sont là
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(
      find.text('${Mg.ageYears(42)} · ${Mg.arrivedOn('20/09/2026')}'),
      findsOneWidget,
    );
    expect(find.text('Rabe Paul'), findsNothing);

    await tester.tap(find.text(Mg.filterExited));
    await tester.pumpAndSettle();
    expect(find.text('Rabe Paul'), findsOneWidget);
    expect(find.text(Mg.stayedFromTo('01/09/2026', '15/09/2026')), findsOneWidget);
    expect(find.text('Rakoto Jean'), findsNothing);

    await tester.tap(find.text(Mg.filterAll));
    await tester.pumpAndSettle();
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text('Rabe Paul'), findsOneWidget);
  });

  testWidgets('malades : état vide et formulaire d\'arrivée', (tester) async {
    final malades = FakeMalades([]);
    final services = await buildServices(FakePresence([]), malades: malades);
    await pumpScreen(tester, MaladesScreen(services: services));
    expect(find.text(Mg.noSick), findsOneWidget);

    await tester.tap(find.text(Mg.newSick));
    await tester.pumpAndSettle();

    // un âge illisible est refusé avant tout enregistrement ; le bouton
    // « Tehirizo » est toujours visible en bas de l'écran
    await tester.enterText(find.widgetWithText(TextField, Mg.sickName), 'Rakoto');
    await tester.enterText(find.widgetWithText(TextField, Mg.sickAge), 'abc');
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(find.text(Mg.ageInvalid), findsOneWidget);
    expect(malades.created, isEmpty);

    // corrigé : enregistré, retour à la liste
    await tester.enterText(find.widgetWithText(TextField, Mg.sickAge), '42');
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(malades.created, ['Rakoto']);
    expect(find.text(Mg.noSick), findsOneWidget); // de retour sur la liste
  });

  testWidgets('biens : onglets permanents / non permanents', (tester) async {
    final services = await buildServices(
      FakePresence([]),
      biens: FakeBiens(
        permanents: const [
          Bien(id: 1, permanent: true, nom: 'Chapelle', date: '2015-03-02'),
          Bien(id: 2, permanent: true, nom: 'Table'),
        ],
        nonPermanents: const [
          Bien(
            id: 1,
            permanent: false,
            nom: 'Sacs de riz',
            nomDonateur: 'Rakoto',
            date: '2026-09-20',
          ),
          Bien(
            id: 2,
            permanent: false,
            nom: 'Chaises',
            date: '2026-09-01',
            dateSortie: '2026-09-15',
          ),
        ],
      ),
    );
    await pumpScreen(tester, BiensScreen(services: services));

    // onglet « Maharitra » par défaut
    expect(find.text('Chapelle'), findsOneWidget);
    expect(find.text(Mg.acquiredOn('02/03/2015')), findsOneWidget);
    expect(find.text(Mg.acquisitionUnknown), findsOneWidget);
    expect(find.text('Sacs de riz'), findsNothing);

    await tester.tap(find.text(Mg.nonPermanent));
    await tester.pumpAndSettle();
    expect(find.text('Sacs de riz'), findsOneWidget);
    expect(find.text('Rakoto · ${Mg.enteredOn('20/09/2026')}'), findsOneWidget);
    expect(find.text(Mg.returnedOn('15/09/2026')), findsOneWidget);
  });

  testWidgets('biens : le formulaire suit l\'onglet actif', (tester) async {
    final biens = FakeBiens();
    final services = await buildServices(FakePresence([]), biens: biens);
    await pumpScreen(tester, BiensScreen(services: services));
    expect(find.text(Mg.noPermanentGoods), findsOneWidget);

    // onglet « Maharitra » : formulaire sans donateur
    await tester.tap(find.text(Mg.newGood));
    await tester.pumpAndSettle();
    expect(find.text(Mg.newPermanentGood), findsOneWidget);
    expect(find.text(Mg.donor), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, Mg.goodName), 'Chapelle');
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(biens.createdPermanent, ['Chapelle']);

    // onglet « Tsy maharitra » : formulaire avec donateur
    await tester.tap(find.text(Mg.nonPermanent));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.newGood));
    await tester.pumpAndSettle();
    expect(find.text(Mg.newNonPermanentGood), findsOneWidget);
    expect(find.text(Mg.donor), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, Mg.goodName), 'Riz');
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(biens.createdNonPermanent, ['Riz']);
  });
}
