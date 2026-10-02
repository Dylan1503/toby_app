import '../database/database_helper.dart';

/// Membre du bureau (Birao) du Toby : 7 postes fixes, composition actuelle
/// uniquement (un titulaire en remplace un autre, sans garder l'historique).
class MembreBirao {
  const MembreBirao({
    required this.id,
    required this.poste,
    this.anarana,
    this.fitandremana,
    this.contact,
    this.mpitandrina = false,
    this.mpiandry = false,
  });

  factory MembreBirao.fromRow(Map<String, Object?> r) => MembreBirao(
        id: r['id_birao'] as int,
        poste: r['poste'] as String,
        anarana: r['anarana'] as String?,
        fitandremana: r['fitandremana'] as String?,
        contact: r['contact'] as String?,
        mpitandrina: r['mpitandrina'] == 1,
        mpiandry: r['mpiandry'] == 1,
      );

  final int id;
  final String poste;
  final String? anarana;

  /// Église d'origine (texte libre, comme pour Malade).
  final String? fitandremana;
  final String? contact;
  final bool mpitandrina;
  final bool mpiandry;

  bool get estVide => anarana == null;
}

/// Les 7 postes du Birao, pré-créés vides à l'installation ; seule leur mise
/// à jour est possible (pas de création ni de suppression de poste).
class BiraoService {
  BiraoService(this.db);

  final DatabaseHelper db;

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// Les 7 postes, dans l'ordre fixe (`biraoPostes`).
  Future<List<MembreBirao>> list() async {
    final database = await db.database;
    final rows = await database.query('birao', orderBy: 'id_birao ASC');
    return rows.map(MembreBirao.fromRow).toList();
  }

  Future<void> update(
    String poste, {
    String? anarana,
    String? fitandremana,
    String? contact,
    bool mpitandrina = false,
    bool mpiandry = false,
  }) async {
    final database = await db.database;
    await database.update(
      'birao',
      {
        'anarana': _clean(anarana),
        'fitandremana': _clean(fitandremana),
        'contact': _clean(contact),
        'mpitandrina': mpitandrina ? 1 : 0,
        'mpiandry': mpiandry ? 1 : 0,
        'is_synced': 0,
      },
      where: 'poste = ?',
      whereArgs: [poste],
    );
  }
}
