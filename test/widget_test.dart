import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/screens/adidy_fiangonana_search.dart';
import 'package:toby_app/screens/adidy_mpiandry_screen.dart';
import 'package:toby_app/screens/adidy_type_detail_screen.dart';
import 'package:toby_app/screens/adidy_type_form_screen.dart';
import 'package:toby_app/screens/adidy_types_screen.dart';
import 'package:toby_app/screens/bien_detail_screen.dart';
import 'package:toby_app/screens/biens_screen.dart';
import 'package:toby_app/screens/birao_screen.dart';
import 'package:toby_app/screens/depense_screen.dart';
import 'package:toby_app/screens/dirigeants_screen.dart';
import 'package:toby_app/screens/fidirana_screen.dart';
import 'package:toby_app/screens/financement_config_screen.dart';
import 'package:toby_app/screens/financement_home_screen.dart';
import 'package:toby_app/screens/formation_detail_screen.dart';
import 'package:toby_app/screens/formations_screen.dart';
import 'package:toby_app/screens/home_screen.dart';
import 'package:toby_app/screens/malade_detail_screen.dart';
import 'package:toby_app/screens/malade_financement_screen.dart';
import 'package:toby_app/screens/malades_screen.dart';
import 'package:toby_app/screens/presents_screen.dart';
import 'package:toby_app/screens/tantara_screen.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/adidy_service.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/entree_financiere_service.dart';
import 'package:toby_app/services/financement_config_service.dart';
import 'package:toby_app/services/financement_summary_service.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/tantara_service.dart';
import 'package:toby_app/services/type_adidy_service.dart';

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
          nomFiangonana: '',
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

    // un titre de dates par groupe, le plus récent en premier — plus de
    // liste de mpiandry affichée d'entrée, juste le résumé (voir
    // PresenceGroupDetailScreen pour le détail, demandé en direct le
    // 2026-10-28).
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
    expect(find.text('2 mpiandry'), findsOneWidget); // A et B, même groupe
    expect(find.text('Rakoto Jean'), findsNothing); // sur sa propre page désormais

    // Taper le titre du groupe A/B ouvre leur détail
    await tester.tap(find.text('22/09/2026 → 25/09/2026'));
    await tester.pumpAndSettle();
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text('Rasoa Marie'), findsOneWidget);
    expect(find.text('${Mg.card('1/101')} · 08:00 → 17:00'), findsOneWidget);

    // Retour, puis le groupe D (encore là)
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('25/09/2026 → ${Mg.stayStill}'));
    await tester.pumpAndSettle();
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

  testWidgets('malades : recherche par nom, combinée au filtre', (tester) async {
    final services = await buildServices(
      FakePresence([]),
      malades: FakeMalades(const [
        Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-09-20'),
        Malade(id: 2, nom: 'Rabe Paul', dateEntree: '2026-09-01'),
      ]),
    );
    await pumpScreen(tester, MaladesScreen(services: services));
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text('Rabe Paul'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.sickSearchHint),
      'rako',
    );
    await tester.pumpAndSettle();
    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text('Rabe Paul'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.sickSearchHint),
      'zzz',
    );
    await tester.pumpAndSettle();
    expect(find.text(Mg.noSick), findsOneWidget);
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

  testWidgets('accueil : accès à Mombamomba ny Toby', (tester) async {
    final services = await buildServices(FakePresence([]));
    await pumpScreen(tester, HomeScreen(services: services));
    // Mombamomba ny Toby est dans le menu latéral.
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.aboutToby));
    await tester.pumpAndSettle();

    expect(find.text(Mg.historyTitle), findsOneWidget);
    expect(find.text(Mg.bureauTitle), findsOneWidget);
    expect(find.text(Mg.leadersTitle), findsOneWidget);
  });

  testWidgets('tantara : pré-remplie, puis modifiée et enregistrée',
      (tester) async {
    final tantara = FakeTantara(const Tantara(
      anarana: 'Toby Ambohimanga',
      teninAndriamanitra: 'Jesosy no fanantenana',
    ));
    await pumpScreen(tester, TantaraScreen(service: tantara));

    expect(find.widgetWithText(TextField, 'Toby Ambohimanga'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Toby Ambohimanga'),
      'Toby Ambohimanga II',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(tantara.saved, ['Toby Ambohimanga II']);
  });

  testWidgets('birao : les 7 postes, un seul modifié', (tester) async {
    final birao = FakeBirao();
    await pumpScreen(tester, BiraoScreen(service: birao));

    // la liste des 7 postes dépasse l'écran : on vérifie chacun en scrollant
    for (final p in biraoPostes) {
      await tester.scrollUntilVisible(
        find.text(Mg.biraoPoste(p)),
        200,
        scrollable: find.byType(Scrollable),
      );
      expect(find.text(Mg.biraoPoste(p)), findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text(Mg.biraoPoste('filoha')),
      -500,
      scrollable: find.byType(Scrollable),
    );
    await tester.tap(find.text(Mg.biraoPoste('filoha')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.memberName),
      'Rakoto Jean',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(birao.updated, ['filoha']);
  });

  testWidgets('ray aman-dreny : état vide, puis ajout d\'un dirigeant',
      (tester) async {
    final dirigeant = FakeDirigeant();
    final services =
        await buildServices(FakePresence([]), dirigeant: dirigeant);
    await pumpScreen(tester, DirigeantsScreen(service: services.dirigeant));
    expect(find.text(Mg.noLeaders), findsOneWidget);

    await tester.tap(find.text(Mg.newLeader));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.memberName),
      'Rakoto Jean',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(dirigeant.created, ['Rakoto Jean']);
  });

  testWidgets('adidy : liste des types vide, puis création', (tester) async {
    final typeAdidy = FakeTypeAdidy();
    await pumpScreen(tester, AdidyTypesScreen(service: typeAdidy));
    expect(find.text(Mg.noAdidyTypes), findsOneWidget);

    await tester.tap(find.text(Mg.newAdidyType));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyTypeName),
      'Vola',
    );
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyCible),
      '18250',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(typeAdidy.created, ['Vola']);
  });

  testWidgets(
      'adidy : fiche d\'un type modifiable (pas encore de versement dessus)',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      unite: 'Ar',
      periodicite: 'annuel',
      cible: 18250,
      pourMpiandry: true,
    );
    final typeAdidy = FakeTypeAdidy([type])..editable = true;
    await pumpScreen(
      tester,
      AdidyTypeDetailScreen(service: typeAdidy, type: type),
    );
    expect(find.byIcon(Icons.edit), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    // pré-rempli avec les valeurs existantes
    expect(find.widgetWithText(TextField, 'Vola'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyTypeName),
      'Vola isan-taona',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(typeAdidy.updated, ['Vola isan-taona']);
  });

  testWidgets(
      'adidy : fiche d\'un type verrouillé (déjà des versements dessus)',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 18250,
      pourMpiandry: true,
    );
    final typeAdidy = FakeTypeAdidy([type])..editable = false;
    await pumpScreen(
      tester,
      AdidyTypeDetailScreen(service: typeAdidy, type: type),
    );
    expect(find.byIcon(Icons.edit), findsNothing);
  });

  testWidgets('adidy : un type verrouillé peut encore devenir de l\'argent',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 18250,
      pourMpiandry: true,
    );
    final typeAdidy = FakeTypeAdidy([type])..editable = false;
    await pumpScreen(
      tester,
      AdidyTypeDetailScreen(service: typeAdidy, type: type),
    );

    await tester.tap(find.text(Mg.adidyTypeMarkArgent));
    await tester.pumpAndSettle();
    expect(find.text(Mg.adidyTypeMarkArgentConfirmTitle), findsOneWidget);

    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    expect(typeAdidy.markedArgent, [1]);
    // sans retour possible : le bouton disparaît, la fiche le signale.
    expect(find.text(Mg.adidyTypeMarkArgent), findsNothing);
    expect(find.text(Mg.adidyTypeArgent), findsOneWidget);
  });

  testWidgets('adidy : type en argent, le champ Singa disparaît',
      (tester) async {
    final typeAdidy = FakeTypeAdidy();
    await pumpScreen(
      tester,
      AdidyTypeFormScreen(service: typeAdidy, pourMpiandry: true),
    );
    expect(find.widgetWithText(TextField, Mg.adidyTypeUnit), findsOneWidget);

    await tester.tap(find.text(Mg.adidyTypeArgent));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, Mg.adidyTypeUnit), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyTypeName),
      'Vola',
    );
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyCible),
      '10000',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(typeAdidy.createdEstArgent, [true]);
  });

  testWidgets('adidy : esory un type depuis sa fiche (désactivation)',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 18250,
      pourMpiandry: true,
    );
    final typeAdidy = FakeTypeAdidy([type]);
    await pumpScreen(
      tester,
      AdidyTypeDetailScreen(service: typeAdidy, type: type),
    );

    await tester.tap(find.text(Mg.adidyTypeRemove));
    await tester.pumpAndSettle();
    expect(find.text(Mg.adidyTypeRemoveConfirmTitle), findsOneWidget);

    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    expect(typeAdidy.deactivated, [1]);
  });

  testWidgets('adidy : taper sur un type dans la liste ouvre sa fiche',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      periodicite: 'annuel',
      cible: 18250,
      pourMpiandry: true,
    );
    final typeAdidy = FakeTypeAdidy([type]);
    await pumpScreen(tester, AdidyTypesScreen(service: typeAdidy));

    await tester.tap(find.text('Vola'));
    await tester.pumpAndSettle();

    expect(find.text(Mg.adidyPeriodicite), findsOneWidget);
  });

  testWidgets('adidy : progression d\'un mpiandry, versement ajouté',
      (tester) async {
    const type = TypeAdidy(
      id: 1,
      nom: 'Vola',
      unite: 'Ar',
      periodicite: 'journalier',
      cible: 18250,
      pourMpiandry: true,
    );
    final adidy = FakeAdidy([const AdidyProgress(type: type, total: 150)]);
    await pumpScreen(
      tester,
      AdidyMpiandryScreen(adidy: adidy, idMpiandry: 1, fullName: 'Rakoto Jean'),
    );

    expect(find.text('Rakoto Jean'), findsOneWidget);
    expect(find.text(Mg.adidyProgress('150', '18250', 'Ar')), findsOneWidget);

    await tester.tap(find.text('Vola'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, Mg.adidyAmount), '50');
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();
    expect(adidy.recorded, [1]);
  });

  testWidgets(
      'adidy : onglets Mpiandry/Fiangonana, le type créé suit l\'onglet actif',
      (tester) async {
    final typeAdidy = FakeTypeAdidy();
    await pumpScreen(tester, AdidyTypesScreen(service: typeAdidy));
    expect(find.text(Mg.noAdidyTypes), findsOneWidget);

    await tester.tap(find.text(Mg.adidyForFiangonana));
    await tester.pumpAndSettle();
    expect(find.text(Mg.noAdidyTypesFiangonana), findsOneWidget);

    await tester.tap(find.text(Mg.newAdidyType));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyTypeName),
      'Vary',
    );
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyCible),
      '120',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(typeAdidy.created, ['Vary']);
    expect(typeAdidy.createdFor, [false]); // onglet Fiangonana actif
  });

  testWidgets(
      'adidy : recherche Fiangonana puis versement mensuel avec mois choisi',
      (tester) async {
    const type = TypeAdidy(
      id: 2,
      nom: 'Vary',
      unite: 'kg',
      periodicite: 'mensuel',
      cible: 120,
      pourMpiandry: false,
    );
    final adidy = FakeAdidy(
      [const AdidyProgress(type: type, total: 10, parMois: {1: 10})],
      [
        {'id_fiangonana': 7, 'nom': 'FJKM Analakely', 'nom_fiangonana': null},
      ],
    );
    final services = await buildServices(FakePresence([]), adidy: adidy);
    await pumpScreen(tester, AdidyFiangonanaSearchScreen(services: services));
    expect(find.text(Mg.adidyFiangonanaSearchEmpty), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyFiangonanaSearchHint),
      'Analakely',
    );
    await tester.pumpAndSettle();
    expect(find.text('FJKM Analakely'), findsOneWidget);

    await tester.tap(find.text('FJKM Analakely'));
    await tester.pumpAndSettle();

    // le détail par mois distingue janvier (payé) des autres mois
    expect(find.text(Mg.adidyMonthRow(Mg.months[0], 10, 'kg')), findsOneWidget);
    expect(find.text(Mg.adidyMonthRow(Mg.months[1], 0, 'kg')), findsOneWidget);

    await tester.tap(find.text('Vary'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, Mg.adidyAmount), '20');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.months[0]));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    expect(adidy.recorded, [2]);
    expect(adidy.recordedMois, [1]);
  });

  testWidgets(
      'adidy : choisir mensuel donne directement une cible répétée chaque mois',
      (tester) async {
    final typeAdidy = FakeTypeAdidy();
    await pumpScreen(
      tester,
      AdidyTypeFormScreen(service: typeAdidy, pourMpiandry: true),
    );
    // journalier par défaut : cible annuelle, pas de choix à faire
    expect(find.text(Mg.adidyCible), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.periodiciteLabel('mensuel')));
    await tester.pumpAndSettle();
    // le champ bascule tout seul, sans interrupteur à activer
    expect(find.text(Mg.adidyCibleMensuelle), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyTypeName),
      'Akoho',
    );
    await tester.enterText(
      find.widgetWithText(TextField, Mg.adidyCibleMensuelle),
      '1',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(typeAdidy.created, ['Akoho']);
    expect(typeAdidy.createdCibleRepetee, [true]);
  });

  testWidgets('adidy : cible répétée chaque mois, la fiche affiche X/12 mois',
      (tester) async {
    const type = TypeAdidy(
      id: 3,
      nom: 'Akoho',
      unite: 'akoho',
      periodicite: 'mensuel',
      cible: 1,
      pourMpiandry: true,
      cibleRepetee: true,
    );
    final adidy = FakeAdidy([
      const AdidyProgress(type: type, total: 3, parMois: {1: 1, 2: 1, 3: 1}),
    ]);
    await pumpScreen(
      tester,
      AdidyMpiandryScreen(adidy: adidy, idMpiandry: 1, fullName: 'Rakoto Jean'),
    );

    expect(find.text(Mg.adidyMonthsDone(3, 12)), findsOneWidget);
    // pas le total/cible classique quand la cible se répète chaque mois
    expect(find.text(Mg.adidyProgress('3', '1', 'akoho')), findsNothing);
  });

  testWidgets('marary : présent, modifiable', (tester) async {
    const present = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-09-20');
    final malades = FakeMalades([present]);
    await pumpScreen(
      tester,
      MaladeDetailScreen(
        service: malades,
        entreeFinanciere: FakeEntreeFinanciere(),
        maladeId: 1,
      ),
    );
    expect(find.byIcon(Icons.edit), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Rakoto Jean'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Rakoto Jean'),
      'Rakoto Jean II',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(malades.updated, ['Rakoto Jean II']);
  });

  testWidgets('marary : sorti, plus d\'icône de modification', (tester) async {
    const sorti = Malade(
      id: 2,
      nom: 'Rabe Paul',
      dateEntree: '2026-09-01',
      dateSortie: '2026-09-15',
    );
    final malades = FakeMalades([sorti]);
    await pumpScreen(
      tester,
      MaladeDetailScreen(
        service: malades,
        entreeFinanciere: FakeEntreeFinanciere(),
        maladeId: 2,
      ),
    );
    expect(find.byIcon(Icons.edit), findsNothing);
  });

  testWidgets('fananana : bien permanent toujours modifiable', (tester) async {
    const permanent = Bien(id: 1, permanent: true, nom: 'Chapelle');
    final biens = FakeBiens(permanents: [permanent]);
    await pumpScreen(
      tester,
      BienDetailScreen(service: biens, bien: permanent),
    );
    expect(find.byIcon(Icons.edit), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Chapelle'),
      'Chapelle rénovée',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(biens.updatedPermanent, ['Chapelle rénovée']);
  });

  testWidgets('fananana : don déjà repris, plus d\'icône de modification',
      (tester) async {
    const repris = Bien(
      id: 2,
      permanent: false,
      nom: 'Sacs de riz',
      date: '2026-09-01',
      dateSortie: '2026-09-10',
    );
    final biens = FakeBiens(nonPermanents: [repris]);
    await pumpScreen(
      tester,
      BienDetailScreen(service: biens, bien: repris),
    );
    expect(find.byIcon(Icons.edit), findsNothing);
  });

  testWidgets('fiofanana : modifiable avant le début', (tester) async {
    // FakeFormations simule aujourd'hui = 2026-09-26
    const future = Formation(
      id: 1,
      titre: 'À venir',
      dateDebut: '2026-10-01',
      dateFin: '2026-10-03',
    );
    final formations = FakeFormations([future]);
    final services =
        await buildServices(FakePresence([]), formations: formations);
    await pumpScreen(
      tester,
      FormationDetailScreen(services: services, formation: future),
    );
    expect(find.byIcon(Icons.edit), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'À venir'),
      'Nouveau titre',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();
    expect(formations.updated, ['Nouveau titre']);
  });

  testWidgets('fiofanana : verrouillée une fois commencée', (tester) async {
    const started = Formation(
      id: 2,
      titre: 'En cours',
      dateDebut: '2026-09-20',
      dateFin: '2026-09-30',
    );
    final formations = FakeFormations([started]);
    final services =
        await buildServices(FakePresence([]), formations: formations);
    await pumpScreen(
      tester,
      FormationDetailScreen(services: services, formation: started),
    );
    expect(find.byIcon(Icons.edit), findsNothing);
  });

  testWidgets('financement : paramètres, pré-rempli puis modifié',
      (tester) async {
    final config = FakeFinancementConfig(
      const FinancementConfig(montantLoyerMensuel: 15000),
    );
    await pumpScreen(tester, FinancementConfigScreen(service: config));
    expect(find.text('15000'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, Mg.droitAdmissionLabel),
      '5000',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(config.saved.single.montantLoyerMensuel, 15000);
    expect(config.saved.single.montantDroitAdmission, 5000);
  });

  testWidgets('financement : fidirana, liste vide puis création',
      (tester) async {
    final entreeFinanciere = FakeEntreeFinanciere();
    await pumpScreen(tester, FidiranaScreen(service: entreeFinanciere));
    expect(find.text(Mg.noFidirana), findsOneWidget);

    await tester.tap(find.text(Mg.newFidirana));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.fidiranaMontant),
      '50000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, Mg.fidiranaNom),
      'Rabe Paul',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(entreeFinanciere.recordedFidirana, [50000.0]);
  });

  testWidgets('financement : une rentrée d\'adidy affiche son type et son payeur',
      (tester) async {
    final entreeFinanciere = FakeEntreeFinanciere(
      const MaladeFinancementInfo(),
      [
        {
          'montant': 5000,
          'date': '2026-10-05',
          'nom': null,
          'motif': null,
          'adidy_type': 'Vola',
          'adidy_payeur': 'Rakoto Jean',
        },
      ],
    );
    await pumpScreen(tester, FidiranaScreen(service: entreeFinanciere));

    expect(find.text('5000 Ar'), findsOneWidget);
    expect(
      find.text('05/10/2026 · ${Mg.fidiranaAdidy('Vola')} · Rakoto Jean'),
      findsOneWidget,
    );
  });

  testWidgets(
      'financement : fiche malade, loyer limité aux mois du séjour',
      (tester) async {
    const malade = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-06-20');
    final entreeFinanciere = FakeEntreeFinanciere(
      const MaladeFinancementInfo(
        loyer: LoyerProgress(
          montantMensuel: 20000,
          parMois: {'2026-06': 20000},
          moisAttendus: ['2026-06', '2026-07', '2026-08'],
        ),
      ),
    );
    await pumpScreen(
      tester,
      MaladeFinancementScreen(service: entreeFinanciere, malade: malade),
    );

    expect(find.text(Mg.adidyMonthsDone(1, 3)), findsOneWidget);
    expect(
      find.text(Mg.adidyMonthRow(Mg.monthYearLabel('2026-06'), 20000, null)),
      findsOneWidget,
    );
    expect(
      find.text(Mg.adidyMonthRow(Mg.monthYearLabel('2026-07'), 0, null)),
      findsOneWidget,
    );

    await tester.tap(find.text(Mg.loyerLabel));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.financementAmountPaid),
      '20000',
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    // seuls les mois du séjour sont proposés, pas une grille des 12 mois
    expect(find.text(Mg.monthYearLabel('2026-09')), findsNothing);
    await tester.tap(find.text(Mg.monthYearLabel('2026-07')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    // le message de succès confirme que le rechargement n'a pas levé
    // d'erreur (silencieusement avalée par le catch générique sinon).
    expect(find.text(Mg.syncSuccess(1)), findsOneWidget);
    expect(entreeFinanciere.recordedLoyerMois, ['2026-07']);
  });

  testWidgets(
      'financement : fiche malade, droit d\'admission, simple total',
      (tester) async {
    const malade = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-06-20');
    final entreeFinanciere = FakeEntreeFinanciere(
      const MaladeFinancementInfo(
        droit: DroitProgress(montantAttendu: 5000, total: 5000),
      ),
    );
    await pumpScreen(
      tester,
      MaladeFinancementScreen(service: entreeFinanciere, malade: malade),
    );

    expect(find.text(Mg.droitLabel), findsOneWidget);
    expect(find.text(Mg.adidyReached), findsOneWidget);

    await tester.tap(find.text(Mg.droitLabel));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextField, Mg.financementAmountPaid),
      '5000',
    );
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    expect(entreeFinanciere.recordedDroit, [5000.0]);
  });

  testWidgets('financement : fiche malade, rien configuré', (tester) async {
    const malade = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-06-20');
    final entreeFinanciere = FakeEntreeFinanciere();
    await pumpScreen(
      tester,
      MaladeFinancementScreen(service: entreeFinanciere, malade: malade),
    );
    expect(find.text(Mg.noFinancementConfig), findsOneWidget);
  });

  testWidgets('financement : fandaniana, liste vide puis création',
      (tester) async {
    final depense = FakeDepense();
    await pumpScreen(tester, DepenseScreen(service: depense));
    expect(find.text(Mg.noDepenses), findsOneWidget);

    await tester.tap(find.text(Mg.newDepense));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, Mg.depenseMontant),
      '15000',
    );
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(depense.created, [15000.0]);
  });

  testWidgets(
      'financement : solde affiché, changement de période recalcule',
      (tester) async {
    final summary = FakeFinancementSummary(
      const FinancementSummary(totalRentrees: 80000, totalDepenses: 20000),
    );
    final services =
        await buildServices(FakePresence([]), financementSummary: summary);
    await pumpScreen(tester, FinancementHomeScreen(services: services));

    expect(find.text('80000 Ar'), findsOneWidget);
    expect(find.text('20000 Ar'), findsOneWidget);
    expect(find.text('60000 Ar'), findsOneWidget);
    expect(summary.requested, [FinancementPeriod.tout]);

    await tester.tap(find.text(Mg.financementPeriodMonth));
    await tester.pumpAndSettle();
    expect(summary.requested, [
      FinancementPeriod.tout,
      FinancementPeriod.moisEnCours,
    ]);

    // Un sous-écran (ici Fandaniana) a pu changer le solde : revenir doit le
    // recalculer, pas juste réafficher l'ancienne valeur en cache.
    await tester.drag(find.byType(Scrollable), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.depenseTitle));
    await tester.pumpAndSettle();
    expect(find.text(Mg.noDepenses), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(summary.requested, [
      FinancementPeriod.tout,
      FinancementPeriod.moisEnCours,
      FinancementPeriod.moisEnCours,
    ]);
  });

  testWidgets('marary : le bouton Fandoavam-bola ouvre la fiche financière',
      (tester) async {
    const present = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-06-20');
    final malades = FakeMalades([present]);
    final config = FakeFinancementConfig(
      const FinancementConfig(montantLoyerMensuel: 20000),
    );
    final entreeFinanciere =
        FakeEntreeFinanciere(const MaladeFinancementInfo(), [], config);
    await pumpScreen(
      tester,
      MaladeDetailScreen(
        service: malades,
        entreeFinanciere: entreeFinanciere,
        maladeId: 1,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(Mg.maladeFinancement));
    await tester.pumpAndSettle();
    expect(find.text(Mg.noFinancementConfig), findsOneWidget);
  });

  testWidgets(
      'marary : pas de bouton Fandoavam-bola si le Toby ne fait payer personne',
      (tester) async {
    const present = Malade(id: 1, nom: 'Rakoto Jean', dateEntree: '2026-06-20');
    final malades = FakeMalades([present]);
    final config = FakeFinancementConfig(); // rien configuré
    final entreeFinanciere =
        FakeEntreeFinanciere(const MaladeFinancementInfo(), [], config);
    await pumpScreen(
      tester,
      MaladeDetailScreen(
        service: malades,
        entreeFinanciere: entreeFinanciere,
        maladeId: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(Mg.maladeFinancement), findsNothing);
  });
}
