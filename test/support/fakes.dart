import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toby_app/app_services.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/api_client.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/birao_service.dart';
import 'package:toby_app/services/dirigeant_service.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/reference_sync_service.dart';
import 'package:toby_app/services/settings_store.dart';
import 'package:toby_app/services/sync_service.dart';
import 'package:toby_app/services/tantara_service.dart';
import 'package:toby_app/theme.dart';

// Les textes attendus viennent de Mg : une correction de traduction ne casse
// donc pas ces tests.

/// Présence factice : évite d'ouvrir SQLite dans un test de widget.
class FakePresence extends PresenceService {
  FakePresence(this.rows) : super(DatabaseHelper());

  final List<Map<String, Object?>> rows;

  @override
  Future<List<Map<String, Object?>>> currentlyPresent() async => rows;

  /// Séjours dont l'historique est regroupé (comme le vrai service).
  List<PresenceStay> stays = [];

  @override
  Future<List<PresenceGroup>> historyGroups() async => groupStays(stays);
}

/// Formations factices : évite d'ouvrir SQLite dans un test de widget.
class FakeFormations extends FormationService {
  FakeFormations(this.formations)
      : super(DatabaseHelper(), clock: () => DateTime(2026, 9, 26));

  final List<Formation> formations;

  @override
  Future<List<Formation>> list() async => formations;
}

/// Malades factices : enregistre les créations au lieu d'écrire en base.
class FakeMalades extends MaladeService {
  FakeMalades(this.malades)
      : super(DatabaseHelper(), clock: () => DateTime(2026, 9, 26));

  final List<Malade> malades;
  final created = <String>[];

  @override
  Future<List<Malade>> list({bool? present}) async =>
      malades.where((m) => present == null || m.isPresent == present).toList();

  @override
  Future<Malade> create({
    required String nom,
    required DateTime dateEntree,
    int? age,
    String? adresse,
    String? sexe,
    String? situationFamiliale,
    int? nombreEnfants,
    String? profession,
    String? nomFiangonana,
    bool mpandray = false,
    bool efaNanaovanaAsa = false,
    String? dinikaFandraisana,
  }) async {
    created.add(nom);
    return Malade(id: 1, nom: nom, dateEntree: '2026-09-26');
  }
}

/// Biens factices : enregistre les créations au lieu d'écrire en base.
class FakeBiens extends BienService {
  FakeBiens({this.permanents = const [], this.nonPermanents = const []})
      : super(DatabaseHelper(), clock: () => DateTime(2026, 9, 26));

  final List<Bien> permanents;
  final List<Bien> nonPermanents;
  final createdPermanent = <String>[];
  final createdNonPermanent = <String>[];

  @override
  Future<List<Bien>> list({required bool permanent}) async =>
      permanent ? permanents : nonPermanents;

  @override
  Future<Bien> createPermanent({
    required String nom,
    String? description,
    DateTime? dateAcquisition,
  }) async {
    createdPermanent.add(nom);
    return Bien(id: 1, permanent: true, nom: nom);
  }

  @override
  Future<Bien> createNonPermanent({
    required String nom,
    required DateTime dateEntree,
    String? description,
    String? nomDonateur,
  }) async {
    createdNonPermanent.add(nom);
    return Bien(id: 1, permanent: false, nom: nom, date: '2026-09-26');
  }
}

/// Tantara factice : évite d'ouvrir SQLite dans un test de widget.
class FakeTantara extends TantaraService {
  FakeTantara([this.tantara]) : super(DatabaseHelper());

  Tantara? tantara;
  final saved = <String>[];

  @override
  Future<Tantara?> get() async => tantara;

  @override
  Future<Tantara> save({
    DateTime? niorenana,
    String? anarana,
    String? teninAndriamanitra,
    String? isanKeritaona,
    String? mampiavaka,
  }) async {
    saved.add(anarana ?? '');
    tantara = Tantara(
      anarana: anarana,
      teninAndriamanitra: teninAndriamanitra,
      isanKeritaona: isanKeritaona,
      mampiavaka: mampiavaka,
    );
    return tantara!;
  }
}

/// Birao factice : évite d'ouvrir SQLite dans un test de widget.
class FakeBirao extends BiraoService {
  FakeBirao([List<MembreBirao>? membres])
      : membres = membres ??
            [for (final p in biraoPostes) MembreBirao(id: 0, poste: p)],
        super(DatabaseHelper());

  List<MembreBirao> membres;
  final updated = <String>[];

  @override
  Future<List<MembreBirao>> list() async => membres;

  @override
  Future<void> update(
    String poste, {
    String? anarana,
    String? fitandremana,
    String? contact,
    bool mpitandrina = false,
    bool mpiandry = false,
  }) async {
    updated.add(poste);
  }
}

/// Dirigeants factices : enregistre les créations au lieu d'écrire en base.
class FakeDirigeant extends DirigeantService {
  FakeDirigeant([this.dirigeants = const []])
      : super(DatabaseHelper(), clock: () => DateTime(2026, 9, 26));

  List<DirigeantToby> dirigeants;
  final created = <String>[];

  @override
  Future<List<DirigeantToby>> list() async => dirigeants;

  @override
  Future<DirigeantToby?> find(int id) async =>
      dirigeants.where((d) => d.id == id).firstOrNull;

  @override
  Future<DirigeantToby> create({
    required String anarana,
    required DateTime dateDebut,
    String? fitandremana,
    String? contact,
    bool mpitandrina = false,
    bool mpiandry = false,
  }) async {
    created.add(anarana);
    return DirigeantToby(id: 1, anarana: anarana, dateDebut: '2026-09-26');
  }
}

/// Synchro factice : ne fait jamais d'appel réseau dans un test de widget.
class FakeSync extends SyncService {
  FakeSync(SettingsStore settings, {this.pending = 0})
      : super(
          api: ApiClient(apiKey: 'k'),
          db: DatabaseHelper(),
          settings: settings,
        );

  final int pending;

  @override
  Future<int> countPending() async => pending;

  @override
  Future<List<Map<String, Object?>>> history() async => [];
}

Future<AppServices> buildServices(
  FakePresence presence, {
  FakeFormations? formations,
  FakeMalades? malades,
  FakeBiens? biens,
  FakeTantara? tantara,
  FakeBirao? birao,
  FakeDirigeant? dirigeant,
  int syncPending = 0,
}) async {
  SharedPreferences.setMockInitialValues({
    'id_toby': 4,
    'num_sinoda': 19,
    'nom_toby': 'Toby A',
    'reference_ready': true,
  });
  final settings = SettingsStore(await SharedPreferences.getInstance());
  return AppServices(
    settings: settings,
    reference: ReferenceSyncService(
      api: ApiClient(apiKey: 'k'),
      db: DatabaseHelper(),
      settings: settings,
    ),
    presence: presence,
    formation: formations ?? FakeFormations([]),
    malade: malades ?? FakeMalades([]),
    bien: biens ?? FakeBiens(),
    tantara: tantara ?? FakeTantara(),
    birao: birao ?? FakeBirao(),
    dirigeant: dirigeant ?? FakeDirigeant(),
    sync: FakeSync(settings, pending: syncPending),
  );
}

/// Affiche [home] comme sur un vrai téléphone : 360 dp de large (720 px à
/// densité 2) et texte agrandi comme dans l'application (`main.dart`). Un
/// écran trop large ou un texte non agrandi cachait des défauts de mise en
/// page (titres écrasés, débordements).
Future<void> pumpScreen(
  WidgetTester tester,
  Widget home, {
  double textScale = 1.15,
}) async {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(textScale),
      ),
      child: child!,
    ),
    home: home,
  ));
  await tester.pumpAndSettle();
}
