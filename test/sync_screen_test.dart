import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/l10n/mg.dart';
import 'package:toby_app/screens/home_screen.dart';
import 'package:toby_app/screens/sync_screen.dart';
import 'package:toby_app/services/api_client.dart';

import 'support/fakes.dart';

/// Synchro factice pilotable : `push` est fourni par le test (succès ou
/// échec), comme les autres faux services du projet — la vraie base n'est
/// jamais ouverte dans un test de widget (voir CLAUDE.md : sqflite_common_ffi
/// bloque indéfiniment sous `testWidgets` sur cet environnement).
class ControllableSync extends FakeSync {
  ControllableSync(super.settings, {int pending = 0}) : _pending = pending;

  int _pending;
  final List<Map<String, Object?>> _history = [];
  Future<int> Function()? onPush;

  @override
  Future<int> countPending() async => _pending;

  @override
  Future<List<Map<String, Object?>>> history() async => _history;

  @override
  Future<int> push() async {
    final sent = await onPush!();
    _pending -= sent;
    _history.insert(0, {
      'date_creation_locale': DateTime(2026, 9, 28).toIso8601String(),
      'date_envoi_serveur': DateTime(2026, 9, 28).toIso8601String(),
      'statut': 'Envoye',
      'nombre_tentatives': 1,
    });
    return sent;
  }

  void fail() {
    onPush = () => throw ApiException(Mg.unreachable);
  }
}

void main() {
  testWidgets('rien à envoyer : bouton désactivé, message à jour',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    await pumpScreen(tester, SyncScreen(service: services.sync));

    expect(find.text(Mg.syncUpToDate), findsOneWidget);
    expect(find.text(Mg.syncNoHistory), findsOneWidget);
    final button =
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, Mg.send));
    expect(button.onPressed, isNull);
  });

  testWidgets('envoi réussi : message de succès, compteur et historique à jour',
      (tester) async {
    final services = await buildServices(FakePresence([]), syncPending: 2);
    final controllable = ControllableSync(services.sync.settings, pending: 2)
      ..onPush = () async => 2;
    await pumpScreen(tester, SyncScreen(service: controllable));

    expect(find.text(Mg.syncPending(2)), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, Mg.send));
    await tester.pumpAndSettle();

    expect(find.text(Mg.syncSuccess(2)), findsOneWidget);
    expect(find.text(Mg.syncUpToDate), findsOneWidget);
    expect(find.text(Mg.statusSent), findsOneWidget);
  });

  testWidgets('échec : message d\'erreur, bouton Andramo indray, rien perdu',
      (tester) async {
    final services = await buildServices(FakePresence([]), syncPending: 1);
    final controllable = ControllableSync(services.sync.settings, pending: 1)..fail();
    await pumpScreen(tester, SyncScreen(service: controllable));

    await tester.tap(find.widgetWithText(FilledButton, Mg.send));
    await tester.pumpAndSettle();

    expect(find.text(Mg.unreachable), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, Mg.retry), findsOneWidget);
    expect(find.text(Mg.syncPending(1)), findsOneWidget); // toujours en attente
  });

  testWidgets('Andramo indray après un échec envoie et efface l\'erreur',
      (tester) async {
    final services = await buildServices(FakePresence([]), syncPending: 1);
    final controllable = ControllableSync(services.sync.settings, pending: 1)..fail();
    await pumpScreen(tester, SyncScreen(service: controllable));

    await tester.tap(find.widgetWithText(FilledButton, Mg.send));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(OutlinedButton, Mg.retry), findsOneWidget);

    controllable.onPush = () async => 1;
    await tester.tap(find.widgetWithText(OutlinedButton, Mg.retry));
    await tester.pumpAndSettle();

    expect(find.text(Mg.syncSuccess(1)), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, Mg.retry), findsNothing);
    expect(find.text(Mg.statusSent), findsOneWidget);
  });

  testWidgets('accueil : la tuile Alefa affiche le nombre en attente',
      (tester) async {
    final services = await buildServices(FakePresence([]), syncPending: 3);
    await pumpScreen(tester, HomeScreen(services: services));
    expect(find.text('3'), findsOneWidget);
    expect(find.text(Mg.send), findsOneWidget);
  });

  testWidgets('accueil : aucun nombre affiché quand tout est envoyé',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    await pumpScreen(tester, HomeScreen(services: services));
    expect(find.text('0'), findsOneWidget); // celui de « Mpiandry eto »
    expect(find.text(Mg.send), findsOneWidget);
  });
}
