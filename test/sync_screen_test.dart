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
    await pumpScreen(
      tester,
      SyncScreen(service: services.sync, restore: services.restore),
    );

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
    await pumpScreen(tester, SyncScreen(service: controllable, restore: services.restore));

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
    await pumpScreen(tester, SyncScreen(service: controllable, restore: services.restore));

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
    await pumpScreen(tester, SyncScreen(service: controllable, restore: services.restore));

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

  testWidgets('restaurer : demande confirmation, annuler ne fait rien',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    final restore = services.restore as FakeRestore;
    var called = false;
    restore.onRestore = () async {
      called = true;
      return 0;
    };
    await pumpScreen(
      tester,
      SyncScreen(service: services.sync, restore: services.restore),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, Mg.restoreButton));
    await tester.pumpAndSettle();
    expect(find.text(Mg.restoreConfirmTitle), findsOneWidget);

    await tester.tap(find.text(Mg.cancel));
    await tester.pumpAndSettle();
    expect(called, isFalse);
  });

  testWidgets('restaurer : confirmé, message avec le nombre restauré',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    final restore = services.restore as FakeRestore;
    restore.onRestore = () async => 5;
    await pumpScreen(
      tester,
      SyncScreen(service: services.sync, restore: services.restore),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, Mg.restoreButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();

    expect(find.text(Mg.restoreSuccess(5)), findsOneWidget);
  });

  testWidgets(
      'restaurer : échec, Andramo indray relance la restauration (pas Alefa)',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    final restore = services.restore as FakeRestore;
    restore.onRestore = () async => throw ApiException(Mg.unreachable);
    await pumpScreen(
      tester,
      SyncScreen(service: services.sync, restore: services.restore),
    );

    await tester.tap(find.widgetWithText(OutlinedButton, Mg.restoreButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Mg.ok));
    await tester.pumpAndSettle();
    expect(find.text(Mg.unreachable), findsOneWidget);

    restore.onRestore = () async => 3;
    await tester.tap(find.widgetWithText(OutlinedButton, Mg.retry));
    await tester.pumpAndSettle();

    expect(find.text(Mg.restoreSuccess(3)), findsOneWidget);
  });

  testWidgets('accueil : le menu affiche le nombre en attente sur Alefa',
      (tester) async {
    final services = await buildServices(FakePresence([]), syncPending: 3);
    await pumpScreen(tester, HomeScreen(services: services));
    // Alefa est dans le menu latéral, pas sur la grille elle-même.
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text(Mg.send), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('accueil : aucun nombre affiché quand tout est envoyé',
      (tester) async {
    final services = await buildServices(FakePresence([]));
    await pumpScreen(tester, HomeScreen(services: services));
    expect(find.text('0'), findsOneWidget); // celui de « Mpiandry eto »
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text(Mg.send), findsOneWidget);
    // Pas de pastille à côté d'Alefa quand il n'y a rien en attente.
    expect(find.text('0'), findsOneWidget); // toujours celui de « Mpiandry eto »
  });
}
