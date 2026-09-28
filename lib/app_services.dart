import 'database/database_helper.dart';
import 'services/api_client.dart';
import 'services/bien_service.dart';
import 'services/formation_service.dart';
import 'services/malade_service.dart';
import 'services/presence_service.dart';
import 'services/reference_sync_service.dart';
import 'services/settings_store.dart';
import 'services/sync_service.dart';

/// Dépendances partagées de l'app (câblage simple, sans injection externe).
class AppServices {
  AppServices({
    required this.settings,
    required this.reference,
    required this.presence,
    required this.formation,
    required this.malade,
    required this.bien,
    required this.sync,
  });

  final SettingsStore settings;
  final ReferenceSyncService reference;
  final PresenceService presence;
  final FormationService formation;
  final MaladeService malade;
  final BienService bien;
  final SyncService sync;

  static Future<AppServices> create() async {
    final settings = await SettingsStore.load();
    final db = DatabaseHelper.instance;
    final api = ApiClient();
    return AppServices(
      settings: settings,
      reference: ReferenceSyncService(api: api, db: db, settings: settings),
      presence: PresenceService(db),
      formation: FormationService(db),
      malade: MaladeService(db),
      bien: BienService(db),
      sync: SyncService(api: api, db: db, settings: settings),
    );
  }
}
