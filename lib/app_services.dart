import 'database/database_helper.dart';
import 'services/adidy_service.dart';
import 'services/api_client.dart';
import 'services/bien_service.dart';
import 'services/birao_service.dart';
import 'services/depense_service.dart';
import 'services/dirigeant_service.dart';
import 'services/entree_financiere_service.dart';
import 'services/financement_config_service.dart';
import 'services/financement_summary_service.dart';
import 'services/formation_service.dart';
import 'services/malade_service.dart';
import 'services/presence_service.dart';
import 'services/reference_sync_service.dart';
import 'services/restore_service.dart';
import 'services/settings_store.dart';
import 'services/sync_service.dart';
import 'services/tantara_service.dart';
import 'services/toby_photo_service.dart';
import 'services/type_adidy_service.dart';

/// Dépendances partagées de l'app (câblage simple, sans injection externe).
class AppServices {
  AppServices({
    required this.settings,
    required this.reference,
    required this.presence,
    required this.formation,
    required this.malade,
    required this.bien,
    required this.tantara,
    required this.birao,
    required this.dirigeant,
    required this.typeAdidy,
    required this.adidy,
    required this.entreeFinanciere,
    required this.financementConfig,
    required this.depense,
    required this.financementSummary,
    required this.sync,
    required this.restore,
    required this.tobyPhoto,
  });

  final SettingsStore settings;
  final ReferenceSyncService reference;
  final PresenceService presence;
  final FormationService formation;
  final MaladeService malade;
  final BienService bien;
  final TantaraService tantara;
  final BiraoService birao;
  final DirigeantService dirigeant;
  final TypeAdidyService typeAdidy;
  final AdidyService adidy;
  final EntreeFinanciereService entreeFinanciere;
  final FinancementConfigService financementConfig;
  final DepenseService depense;
  final FinancementSummaryService financementSummary;
  final SyncService sync;
  final RestoreService restore;
  final TobyPhotoService tobyPhoto;

  static Future<AppServices> create() async {
    final settings = await SettingsStore.load();
    final db = DatabaseHelper.instance;
    final api = ApiClient();
    final typeAdidy = TypeAdidyService(db);
    final financementConfig = FinancementConfigService(db);
    return AppServices(
      settings: settings,
      reference: ReferenceSyncService(api: api, db: db, settings: settings),
      presence: PresenceService(db),
      formation: FormationService(db),
      malade: MaladeService(db),
      bien: BienService(db),
      tantara: TantaraService(db),
      birao: BiraoService(db),
      dirigeant: DirigeantService(db),
      typeAdidy: typeAdidy,
      adidy: AdidyService(db, types: typeAdidy),
      entreeFinanciere: EntreeFinanciereService(db, config: financementConfig),
      financementConfig: financementConfig,
      depense: DepenseService(db),
      financementSummary: FinancementSummaryService(db),
      sync: SyncService(api: api, db: db, settings: settings),
      restore: RestoreService(api: api, db: db, settings: settings),
      tobyPhoto: TobyPhotoService(db),
    );
  }
}
