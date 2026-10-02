import '../database/database_helper.dart';
import '../utils/dates.dart';

/// Historique du Toby (Tantara). Une seule fiche par Toby, modifiable.
class Tantara {
  const Tantara({
    this.niorenana,
    this.anarana,
    this.teninAndriamanitra,
    this.isanKeritaona,
    this.mampiavaka,
  });

  factory Tantara.fromRow(Map<String, Object?> r) => Tantara(
        niorenana: r['niorenana'] as String?,
        anarana: r['anarana'] as String?,
        teninAndriamanitra: r['tenin_andriamanitra'] as String?,
        isanKeritaona: r['isan_keritaona'] as String?,
        mampiavaka: r['mampiavaka'] as String?,
      );

  /// Date de fondation du Toby (`YYYY-MM-DD`).
  final String? niorenana;

  /// Appellation du Toby, distincte du nom choisi en configuration.
  final String? anarana;

  /// Slogan biblique.
  final String? teninAndriamanitra;

  /// Date de la fête annuelle, en texte libre (ex. « 2e dimanche d'octobre »).
  final String? isanKeritaona;

  /// Ce qui distingue ce Toby des autres.
  final String? mampiavaka;
}

/// Fiche unique d'identité du Toby, locale et à synchroniser.
class TantaraService {
  TantaraService(this.db);

  final DatabaseHelper db;

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<Tantara?> get() async {
    final database = await db.database;
    final rows = await database.query('toby_tantara', limit: 1);
    return rows.isEmpty ? null : Tantara.fromRow(rows.first);
  }

  /// Crée la fiche si elle n'existe pas encore, sinon met à jour la ligne
  /// unique existante (et la remet à envoyer).
  Future<Tantara> save({
    DateTime? niorenana,
    String? anarana,
    String? teninAndriamanitra,
    String? isanKeritaona,
    String? mampiavaka,
  }) async {
    final database = await db.database;
    final existing = await database.query('toby_tantara', limit: 1);
    final values = {
      'niorenana': niorenana == null ? null : dayString(niorenana),
      'anarana': _clean(anarana),
      'tenin_andriamanitra': _clean(teninAndriamanitra),
      'isan_keritaona': _clean(isanKeritaona),
      'mampiavaka': _clean(mampiavaka),
    };
    if (existing.isEmpty) {
      await db.insertLocal('toby_tantara', values);
    } else {
      await database.update(
        'toby_tantara',
        {...values, 'is_synced': 0},
        where: 'id_tantara = ?',
        whereArgs: [existing.first['id_tantara']],
      );
    }
    return (await get())!;
  }
}
