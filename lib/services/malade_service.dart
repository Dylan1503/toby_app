import '../database/database_helper.dart';
import '../utils/dates.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Malade accueilli au Toby. Dates au format `YYYY-MM-DD` (jour local).
/// Sans date de sortie, le malade est toujours présent.
class Malade {
  const Malade({
    required this.id,
    required this.nom,
    required this.dateEntree,
    this.age,
    this.adresse,
    this.sexe,
    this.situationFamiliale,
    this.nombreEnfants,
    this.profession,
    this.nomFiangonana,
    this.mpandray = false,
    this.efaNanaovanaAsa = false,
    this.dinikaFandraisana,
    this.dateSortie,
  });

  factory Malade.fromRow(Map<String, Object?> r) => Malade(
        id: r['id_malade'] as int,
        nom: r['nom'] as String,
        age: r['age'] as int?,
        adresse: r['adresse'] as String?,
        sexe: r['sexe'] as String?,
        situationFamiliale: r['situation_familiale'] as String?,
        nombreEnfants: r['nombre_enfants'] as int?,
        profession: r['profession'] as String?,
        nomFiangonana: r['nom_fiangonana'] as String?,
        mpandray: r['mpandray'] == 1,
        efaNanaovanaAsa: r['efa_nanaovana_asa'] == 1,
        dinikaFandraisana: r['dinika_fandraisana'] as String?,
        dateEntree: r['date_entree'] as String,
        dateSortie: r['date_sortie'] as String?,
      );

  final int id;
  final String nom;
  final int? age;
  final String? adresse;
  final String? sexe;
  final String? situationFamiliale;
  final int? nombreEnfants;
  final String? profession;

  /// Église d'origine (texte libre, distincte de la table `fiangonana`).
  final String? nomFiangonana;
  final bool mpandray;

  /// « Efa nanaovana asa » : a déjà fait un service.
  final bool efaNanaovanaAsa;

  /// Description du plan d'accueil (dinika fandraisana).
  final String? dinikaFandraisana;
  final String dateEntree;
  final String? dateSortie;

  bool get isPresent => dateSortie == null;
}

/// Malades du Toby : enregistrés à l'arrivée, date de sortie posée séparément
/// à la guérison. Toutes les données sont locales et à synchroniser.
class MaladeService {
  MaladeService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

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
    final name = nom.trim();
    if (name.isEmpty) throw const ScanException(Mg.sickNameRequired);
    if (age != null && (age < 0 || age > 120)) {
      throw const ScanException(Mg.ageInvalid);
    }
    if (nombreEnfants != null && (nombreEnfants < 0 || nombreEnfants > 30)) {
      throw const ScanException(Mg.childrenInvalid);
    }
    final entree = dayString(dateEntree);
    if (entree.compareTo(today()) > 0) {
      throw const ScanException(Mg.arrivalFuture);
    }

    final id = await db.insertLocal('malade', {
      'nom': name,
      'age': age,
      'adresse': _clean(adresse),
      'sexe': _clean(sexe),
      'situation_familiale': _clean(situationFamiliale),
      'nombre_enfants': nombreEnfants,
      'profession': _clean(profession),
      'nom_fiangonana': _clean(nomFiangonana),
      'mpandray': mpandray ? 1 : 0,
      'efa_nanaovana_asa': efaNanaovanaAsa ? 1 : 0,
      'dinika_fandraisana': _clean(dinikaFandraisana),
      'date_entree': entree,
    });
    return (await find(id))!;
  }

  /// Modifie un malade encore présent. Verrouillé dès que la date de sortie
  /// est posée : un malade sorti ne doit plus changer. Remet la ligne à
  /// envoyer, même si elle avait déjà été synchronisée.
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
    final name = nom.trim();
    if (name.isEmpty) throw const ScanException(Mg.sickNameRequired);
    if (age != null && (age < 0 || age > 120)) {
      throw const ScanException(Mg.ageInvalid);
    }
    if (nombreEnfants != null && (nombreEnfants < 0 || nombreEnfants > 30)) {
      throw const ScanException(Mg.childrenInvalid);
    }
    final entree = dayString(dateEntree);
    if (entree.compareTo(today()) > 0) {
      throw const ScanException(Mg.arrivalFuture);
    }

    final database = await db.database;
    final changed = await database.update(
      'malade',
      {
        'nom': name,
        'age': age,
        'adresse': _clean(adresse),
        'sexe': _clean(sexe),
        'situation_familiale': _clean(situationFamiliale),
        'nombre_enfants': nombreEnfants,
        'profession': _clean(profession),
        'nom_fiangonana': _clean(nomFiangonana),
        'mpandray': mpandray ? 1 : 0,
        'efa_nanaovana_asa': efaNanaovanaAsa ? 1 : 0,
        'dinika_fandraisana': _clean(dinikaFandraisana),
        'date_entree': entree,
        'is_synced': 0,
      },
      where: 'id_malade = ? AND date_sortie IS NULL',
      whereArgs: [id],
    );
    if (changed == 0) throw const ScanException(Mg.sickLocked);
    return (await find(id))!;
  }

  Future<Malade?> find(int id) async {
    final database = await db.database;
    final rows = await database.query(
      'malade',
      where: 'id_malade = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Malade.fromRow(rows.first);
  }

  /// [present] : true = seulement les présents, false = seulement les sortis,
  /// null = tous. Les arrivées les plus récentes d'abord.
  Future<List<Malade>> list({bool? present}) async {
    final database = await db.database;
    final where = switch (present) {
      true => 'date_sortie IS NULL',
      false => 'date_sortie IS NOT NULL',
      null => null,
    };
    final rows = await database.query(
      'malade',
      where: where,
      orderBy: 'date_entree DESC, id_malade DESC',
    );
    return rows.map(Malade.fromRow).toList();
  }

  Future<int> countPresent() async {
    final database = await db.database;
    final rows = await database
        .rawQuery('SELECT COUNT(*) AS n FROM malade WHERE date_sortie IS NULL');
    return rows.first['n'] as int;
  }

  /// Pose la date de sortie (guérison). Remet la ligne à envoyer, même si elle
  /// avait déjà été synchronisée.
  Future<void> recordSortie(Malade malade, DateTime date) async {
    final sortie = dayString(date);
    if (sortie.compareTo(malade.dateEntree) < 0) {
      throw ScanException(
        Mg.exitBeforeArrival(displayDay(malade.dateEntree)),
      );
    }
    if (sortie.compareTo(today()) > 0) {
      throw const ScanException(Mg.exitFuture);
    }
    final database = await db.database;
    final changed = await database.update(
      'malade',
      {'date_sortie': sortie, 'is_synced': 0},
      where: 'id_malade = ? AND date_sortie IS NULL',
      whereArgs: [malade.id],
    );
    if (changed == 0) throw const ScanException(Mg.exitAlreadyRecorded);
  }
}
