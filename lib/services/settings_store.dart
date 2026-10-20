import 'package:shared_preferences/shared_preferences.dart';

/// Configuration locale du téléphone (un téléphone = un Toby) et état du
/// téléchargement des données de référence.
class SettingsStore {
  SettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<SettingsStore> load() async =>
      SettingsStore(await SharedPreferences.getInstance());

  static const _kIdToby = 'id_toby';
  static const _kNumSinoda = 'num_sinoda';
  static const _kNomToby = 'nom_toby';
  static const _kReady = 'reference_ready';

  int? get idToby => _prefs.getInt(_kIdToby);
  int? get numSinoda => _prefs.getInt(_kNumSinoda);
  String? get nomToby => _prefs.getString(_kNomToby);

  Future<void> saveToby({
    required int id,
    required int numSinoda,
    required String nom,
  }) async {
    await _prefs.setInt(_kIdToby, id);
    await _prefs.setInt(_kNumSinoda, numSinoda);
    await _prefs.setString(_kNomToby, nom);
  }

  /// Vrai seulement quand mpiandry ET fiangonana sont entièrement téléchargés.
  bool get referenceReady => _prefs.getBool(_kReady) ?? false;
  Future<void> setReferenceReady() => _prefs.setBool(_kReady, true);

  /// Dernier `id` reçu pour une table : point de reprise du téléchargement.
  int cursor(String table) => _prefs.getInt('cursor_$table') ?? 0;
  Future<void> setCursor(String table, int value) =>
      _prefs.setInt('cursor_$table', value);

  bool isTableDone(String table) => _prefs.getBool('done_$table') ?? false;
  Future<void> setTableDone(String table) =>
      _prefs.setBool('done_$table', true);

  /// Plus grand `updated_at` (serveur) vu pour cette table lors du dernier
  /// téléchargement ou de la dernière actualisation ; null si jamais fait.
  String? lastRefreshAt(String table) => _prefs.getString('last_refresh_$table');
  Future<void> setLastRefreshAt(String table, String value) =>
      _prefs.setString('last_refresh_$table', value);
}
