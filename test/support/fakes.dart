import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toby_app/app_services.dart';
import 'package:toby_app/database/database_helper.dart';
import 'package:toby_app/services/adidy_service.dart';
import 'package:toby_app/services/api_client.dart';
import 'package:toby_app/services/bien_service.dart';
import 'package:toby_app/services/birao_service.dart';
import 'package:toby_app/services/depense_service.dart';
import 'package:toby_app/services/dirigeant_service.dart';
import 'package:toby_app/services/entree_financiere_service.dart';
import 'package:toby_app/services/financement_config_service.dart';
import 'package:toby_app/services/financement_summary_service.dart';
import 'package:toby_app/services/formation_service.dart';
import 'package:toby_app/services/malade_service.dart';
import 'package:toby_app/services/presence_service.dart';
import 'package:toby_app/services/reference_sync_service.dart';
import 'package:toby_app/services/restore_service.dart';
import 'package:toby_app/services/settings_store.dart';
import 'package:toby_app/services/sync_service.dart';
import 'package:toby_app/services/tantara_service.dart';
import 'package:toby_app/services/toby_photo_service.dart';
import 'package:toby_app/services/type_adidy_service.dart';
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
  final updated = <String>[]; // titres modifiés

  @override
  Future<List<Formation>> list() async => formations;

  @override
  Future<Formation?> find(int id) async =>
      formations.where((f) => f.id == id).firstOrNull;

  @override
  Future<List<Map<String, Object?>>> attendance(Formation formation) async =>
      const [];

  @override
  Future<Formation> update({
    required int id,
    required String titre,
    required DateTime debut,
    required DateTime fin,
  }) async {
    updated.add(titre);
    return Formation(
      id: id,
      titre: titre,
      dateDebut: FormationService.dayString(debut),
      dateFin: FormationService.dayString(fin),
    );
  }
}

/// Malades factices : enregistre les créations au lieu d'écrire en base.
class FakeMalades extends MaladeService {
  FakeMalades(this.malades)
      : super(DatabaseHelper(), clock: () => DateTime(2026, 9, 26));

  final List<Malade> malades;
  final created = <String>[];
  final updated = <String>[]; // noms modifiés

  @override
  Future<List<Malade>> list({bool? present}) async =>
      malades.where((m) => present == null || m.isPresent == present).toList();

  @override
  Future<Malade?> find(int id) async =>
      malades.where((m) => m.id == id).firstOrNull;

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

  @override
  Future<Malade> update({
    required int id,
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
    updated.add(nom);
    return Malade(id: id, nom: nom, dateEntree: '2026-09-26');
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
  final updatedPermanent = <String>[];
  final updatedNonPermanent = <String>[];

  @override
  Future<List<Bien>> list({required bool permanent}) async =>
      permanent ? permanents : nonPermanents;

  @override
  Future<Bien?> find({required bool permanent, required int id}) async =>
      (permanent ? permanents : nonPermanents)
          .where((b) => b.id == id)
          .firstOrNull;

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

  @override
  Future<Bien> updatePermanent({
    required int id,
    required String nom,
    String? description,
    DateTime? dateAcquisition,
  }) async {
    updatedPermanent.add(nom);
    return Bien(id: id, permanent: true, nom: nom);
  }

  @override
  Future<Bien> updateNonPermanent({
    required int id,
    required String nom,
    required DateTime dateEntree,
    String? description,
    String? nomDonateur,
  }) async {
    updatedNonPermanent.add(nom);
    return Bien(id: id, permanent: false, nom: nom, date: '2026-09-26');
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

/// Types d'adidy factices : évite d'ouvrir SQLite dans un test de widget.
class FakeTypeAdidy extends TypeAdidyService {
  FakeTypeAdidy([this.types = const []]) : super(DatabaseHelper());

  List<TypeAdidy> types;
  final created = <String>[];
  final createdFor = <bool>[]; // pourMpiandry reçu, un par création
  final createdCibleRepetee = <bool>[]; // cibleRepetee reçu, un par création
  final createdEstArgent = <bool>[]; // estArgent reçu, un par création
  final updated = <String>[]; // noms modifiés
  final deactivated = <int>[]; // ids désactivés
  final markedArgent = <int>[]; // ids passés en argent

  /// Simule le verrouillage (déjà des versements dessus) ; vrai par défaut.
  bool editable = true;

  @override
  Future<List<TypeAdidy>> list({
    required bool pourMpiandry,
    bool activeOnly = true,
  }) async =>
      types.where((t) => t.pourMpiandry == pourMpiandry && (!activeOnly || t.actif)).toList();

  @override
  Future<TypeAdidy> create({
    required String nom,
    required String periodicite,
    required double cible,
    required bool pourMpiandry,
    String? unite,
    bool cibleRepetee = false,
    bool estArgent = false,
  }) async {
    created.add(nom);
    createdFor.add(pourMpiandry);
    createdCibleRepetee.add(cibleRepetee);
    createdEstArgent.add(estArgent);
    return TypeAdidy(
      id: 1,
      nom: nom,
      periodicite: periodicite,
      cible: cible,
      pourMpiandry: pourMpiandry,
      unite: estArgent ? uniteArgent : unite,
      cibleRepetee: cibleRepetee,
      estArgent: estArgent,
    );
  }

  @override
  Future<TypeAdidy?> find(int id) async =>
      types.where((t) => t.id == id).firstOrNull;

  @override
  Future<bool> canEdit(int idTypeAdidy) async => editable;

  @override
  Future<TypeAdidy> update({
    required int id,
    required String nom,
    required String periodicite,
    required double cible,
    String? unite,
    bool cibleRepetee = false,
    bool estArgent = false,
  }) async {
    if (!editable) throw const ScanException('verrouillé');
    updated.add(nom);
    final i = types.indexWhere((t) => t.id == id);
    final newType = TypeAdidy(
      id: id,
      nom: nom,
      periodicite: periodicite,
      cible: cible,
      pourMpiandry: types[i].pourMpiandry,
      unite: estArgent ? uniteArgent : unite,
      cibleRepetee: cibleRepetee,
      estArgent: estArgent,
    );
    types = [...types]..[i] = newType;
    return newType;
  }

  /// Comme le vrai service : permis même verrouillé ([editable] faux).
  @override
  Future<TypeAdidy> markArgent(int id) async {
    markedArgent.add(id);
    final i = types.indexWhere((t) => t.id == id);
    final t = types[i];
    final newType = TypeAdidy(
      id: t.id,
      nom: t.nom,
      periodicite: t.periodicite,
      cible: t.cible,
      pourMpiandry: t.pourMpiandry,
      unite: uniteArgent,
      actif: t.actif,
      cibleRepetee: t.cibleRepetee,
      estArgent: true,
    );
    types = [...types]..[i] = newType;
    return newType;
  }

  @override
  Future<void> deactivate(int id) async {
    deactivated.add(id);
    final i = types.indexWhere((t) => t.id == id);
    types = [...types]
      ..[i] = TypeAdidy(
        id: types[i].id,
        nom: types[i].nom,
        periodicite: types[i].periodicite,
        cible: types[i].cible,
        pourMpiandry: types[i].pourMpiandry,
        unite: types[i].unite,
        actif: false,
        cibleRepetee: types[i].cibleRepetee,
        estArgent: types[i].estArgent,
      );
  }
}

/// Versements d'adidy factices : évite d'ouvrir SQLite dans un test de widget.
class FakeAdidy extends AdidyService {
  FakeAdidy([this.progress = const [], this.fiangonanaResults = const []])
      : super(DatabaseHelper());

  List<AdidyProgress> progress;
  List<Map<String, Object?>> fiangonanaResults;
  final recorded = <int>[]; // id_type_adidy enregistrés
  final recordedMois = <int?>[];

  @override
  Future<List<AdidyProgress>> progressForMpiandry(
    int idMpiandry, {
    int? annee,
  }) async =>
      progress;

  @override
  Future<List<AdidyProgress>> progressForFiangonana(
    int idFiangonana, {
    int? annee,
  }) async =>
      progress;

  @override
  Future<void> recordVersementMpiandry({
    required int idTypeAdidy,
    required int idMpiandry,
    required double montant,
    DateTime? date,
    int? moisConcerne,
  }) async {
    recorded.add(idTypeAdidy);
    recordedMois.add(moisConcerne);
  }

  @override
  Future<void> recordVersementFiangonana({
    required int idTypeAdidy,
    required int idFiangonana,
    required double montant,
    DateTime? date,
    int? moisConcerne,
  }) async {
    recorded.add(idTypeAdidy);
    recordedMois.add(moisConcerne);
  }

  @override
  Future<List<Map<String, Object?>>> searchFiangonana(
    String query, {
    required int numSinoda,
  }) async =>
      fiangonanaResults;
}

/// Configuration Financement factice : évite d'ouvrir SQLite dans un test de
/// widget.
class FakeFinancementConfig extends FinancementConfigService {
  FakeFinancementConfig([this.config]) : super(DatabaseHelper());

  FinancementConfig? config;
  final saved = <FinancementConfig>[];

  @override
  Future<FinancementConfig?> get() async => config;

  @override
  Future<FinancementConfig> save({
    double? montantLoyerMensuel,
    double? montantDroitAdmission,
  }) async {
    final c = FinancementConfig(
      montantLoyerMensuel: montantLoyerMensuel,
      montantDroitAdmission: montantDroitAdmission,
    );
    saved.add(c);
    config = c;
    return c;
  }
}

/// Rentrées financières factices : évite d'ouvrir SQLite dans un test de widget.
class FakeEntreeFinanciere extends EntreeFinanciereService {
  FakeEntreeFinanciere([
    this.info = const MaladeFinancementInfo(),
    this.fidiranaRows = const [],
    FinancementConfigService? config,
  ]) : super(DatabaseHelper(), config: config);

  MaladeFinancementInfo info;
  List<Map<String, Object?>> fidiranaRows;
  final recordedLoyerMois = <String>[];
  final recordedDroit = <double>[];
  final recordedFidirana = <double>[];

  @override
  Future<MaladeFinancementInfo> progressForMalade(Malade malade) async => info;

  @override
  Future<void> recordLoyer({
    required Malade malade,
    required double montant,
    required String moisConcerne,
    DateTime? date,
  }) async {
    recordedLoyerMois.add(moisConcerne);
  }

  @override
  Future<void> recordDroitAdmission({
    required Malade malade,
    required double montant,
    DateTime? date,
  }) async {
    recordedDroit.add(montant);
  }

  @override
  Future<void> recordFidirana({
    required double montant,
    String? nom,
    String? motif,
    DateTime? date,
  }) async {
    recordedFidirana.add(montant);
  }

  @override
  Future<List<Map<String, Object?>>> listFidirana() async => fidiranaRows;
}

/// Dépenses factices : évite d'ouvrir SQLite dans un test de widget.
class FakeDepense extends DepenseService {
  FakeDepense([this.depenses = const []]) : super(DatabaseHelper());

  List<Depense> depenses;
  final created = <double>[];

  @override
  Future<List<Depense>> list() async => depenses;

  @override
  Future<Depense> create({
    required double montant,
    required DateTime date,
    String? motif,
  }) async {
    created.add(montant);
    return Depense(id: 1, montant: montant, motif: motif, date: '2026-09-26');
  }
}

/// Solde financier factice : évite d'ouvrir SQLite dans un test de widget.
class FakeFinancementSummary extends FinancementSummaryService {
  FakeFinancementSummary([this.result = const FinancementSummary(totalRentrees: 0, totalDepenses: 0)])
      : super(DatabaseHelper());

  FinancementSummary result;
  final requested = <FinancementPeriod>[];

  @override
  Future<FinancementSummary> summary(FinancementPeriod period) async {
    requested.add(period);
    return result;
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

/// Restauration factice : ne fait jamais d'appel réseau dans un test de widget.
class FakeRestore extends RestoreService {
  FakeRestore(SettingsStore settings)
      : super(
          api: ApiClient(apiKey: 'k'),
          db: DatabaseHelper(),
          settings: settings,
        );

  Future<int> Function()? onRestore;

  @override
  Future<int> restore() async => onRestore!();
}

Future<AppServices> buildServices(
  FakePresence presence, {
  FakeFormations? formations,
  FakeMalades? malades,
  FakeBiens? biens,
  FakeTantara? tantara,
  FakeBirao? birao,
  FakeDirigeant? dirigeant,
  FakeTypeAdidy? typeAdidy,
  FakeAdidy? adidy,
  FakeEntreeFinanciere? entreeFinanciere,
  FakeFinancementConfig? financementConfig,
  FakeDepense? depense,
  FakeFinancementSummary? financementSummary,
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
    typeAdidy: typeAdidy ?? FakeTypeAdidy(),
    adidy: adidy ?? FakeAdidy(),
    entreeFinanciere: entreeFinanciere ?? FakeEntreeFinanciere(),
    financementConfig: financementConfig ?? FakeFinancementConfig(),
    depense: depense ?? FakeDepense(),
    financementSummary: financementSummary ?? FakeFinancementSummary(),
    sync: FakeSync(settings, pending: syncPending),
    restore: FakeRestore(settings),
    tobyPhoto: TobyPhotoService(DatabaseHelper()),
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
