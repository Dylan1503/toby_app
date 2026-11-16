import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/screens/biens_screen.dart';
import 'package:toby_app/screens/bien_form_screen.dart';
import 'package:toby_app/screens/formation_form_screen.dart';
import 'package:toby_app/screens/formations_screen.dart';
import 'package:toby_app/screens/home_screen.dart';
import 'package:toby_app/screens/malade_form_screen.dart';
import 'package:toby_app/screens/malades_screen.dart';
import 'package:toby_app/screens/presents_screen.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';

import 'support/fakes.dart';

/// Texte au maximum de ce que l'application autorise (1,6) sur un écran de
/// 360 dp : rien ne doit déborder et les titres ne doivent pas être écrasés
/// (une pastille à droite d'une ligne de liste avait réduit un titre à
/// quelques lettres par ligne, sans aucune erreur Flutter).
const _maxScale = 1.6;
const _longName =
    'Fiofanana momba ny fanompoana ho an\'ny mpiandry vaovao any Ambohijanaka';

/// Un titre de liste doit garder au moins 40 % de la largeur de l'écran.
void _expectNotSqueezed(WidgetTester tester, Finder title) {
  final width = tester.getSize(title).width;
  expect(width, greaterThan(360 * 0.4),
      reason: 'titre écrasé : ${tester.widget<Text>(title).data}');
}

void main() {
  testWidgets('accueil : long nom de Toby, texte agrandi', (tester) async {
    final services = await buildServices(FakePresence([{'nom': 'A'}]));
    await pumpScreen(tester, HomeScreen(services: services),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);
    expect(find.text(Mg.scanCard), findsOneWidget);
  });

  testWidgets('formations : titre long + « en cours », texte agrandi',
      (tester) async {
    final services = await buildServices(
      FakePresence([]),
      formations: FakeFormations([
        const Formation(
          id: 1,
          titre: _longName,
          dateDebut: '2026-09-25',
          dateFin: '2026-09-27',
          presenceCount: 12,
        ),
      ]),
    );
    await pumpScreen(tester, FormationsScreen(services: services),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);
    expect(find.text(Mg.ongoing), findsOneWidget);
    _expectNotSqueezed(tester, find.text(_longName));
  });

  testWidgets('historique des mpiandry : nom long, texte agrandi',
      (tester) async {
    const nom = 'RAKOTOMALALA Andriamahefa Jean Baptiste';
    final presence = FakePresence([]);
    presence.stays = [
      PresenceStay(
        id: 1,
        fullName: nom,
        numCarte: '12/105',
        nomFiangonana: '',
        entree: DateTime(2026, 9, 22, 18),
        sortie: DateTime(2026, 9, 25, 9),
      ),
    ];
    await pumpScreen(tester, PresentsScreen(presence: presence),
        textScale: _maxScale);
    await tester.tap(find.text(Mg.tabHistory));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('22/09/2026 → 25/09/2026'), findsOneWidget);

    // Le nom n'est plus affiché que sur la fiche du groupe (voir
    // PresenceGroupDetailScreen, demandé en direct le 2026-10-28).
    await tester.tap(find.text('22/09/2026 → 25/09/2026'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    _expectNotSqueezed(tester, find.text(nom));
  });

  testWidgets('malades : nom long, texte agrandi', (tester) async {
    final services = await buildServices(
      FakePresence([]),
      malades: FakeMalades(const [
        Malade(
          id: 1,
          nom: 'RAKOTOMALALA Andriamahefa Jean Baptiste',
          age: 42,
          dateEntree: '2026-09-20',
        ),
      ]),
    );
    await pumpScreen(tester, MaladesScreen(services: services),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);
    _expectNotSqueezed(
        tester, find.text('RAKOTOMALALA Andriamahefa Jean Baptiste'));
    // les trois filtres restent affichés
    expect(find.text(Mg.filterPresent), findsOneWidget);
    expect(find.text(Mg.filterExited), findsOneWidget);
    expect(find.text(Mg.filterAll), findsOneWidget);
  });

  testWidgets('biens : nom et donateur longs, texte agrandi', (tester) async {
    const nom = 'Sacs de riz offerts pour la fête de fin d\'année du Toby';
    final services = await buildServices(
      FakePresence([]),
      biens: FakeBiens(
        permanents: const [
          Bien(id: 1, permanent: true, nom: nom, date: '2015-03-02'),
        ],
      ),
    );
    await pumpScreen(tester, BiensScreen(services: services),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);
    _expectNotSqueezed(tester, find.text(nom));
  });

  testWidgets('formulaires : aucun débordement, texte agrandi', (tester) async {
    final services = await buildServices(FakePresence([]));

    await pumpScreen(tester, MaladeFormScreen(service: services.malade),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);

    await pumpScreen(
        tester, BienFormScreen(service: services.bien, permanent: false),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);

    await pumpScreen(tester, FormationFormScreen(service: services.formation),
        textScale: _maxScale);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bouton « Tehirizo » et message d\'erreur restent visibles',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    await pumpScreen(tester, MaladeFormScreen(service: services.malade),
        textScale: _maxScale);

    await tester.enterText(find.widgetWithText(TextField, Mg.sickAge), 'abc');
    await tester.tap(find.text(Mg.save));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text(Mg.ageInvalid), findsOneWidget);
    // le bouton est entièrement dans l'écran (800 dp de haut)
    final bottom = tester.getBottomLeft(find.text(Mg.save)).dy;
    expect(bottom, lessThanOrEqualTo(800));
  });
}
