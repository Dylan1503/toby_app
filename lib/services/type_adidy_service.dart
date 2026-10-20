import '../database/database_helper.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Périodicités possibles : purement informatives pour journalier/annuel (le
/// suivi reste une somme annuelle cumulée, voir [AdidyService]). Un type
/// mensuel peut en plus choisir [TypeAdidy.cibleRepetee].
const adidyPeriodicites = <String>['journalier', 'mensuel', 'annuel'];

/// Type d'adidy configuré librement par un Toby (ex. « Vary », « Vola »,
/// « Akoho »...), avec une cible tapée à la main par le gérant.
class TypeAdidy {
  const TypeAdidy({
    required this.id,
    required this.nom,
    required this.periodicite,
    required this.cible,
    required this.pourMpiandry,
    this.unite,
    this.actif = true,
    this.cibleRepetee = false,
  });

  factory TypeAdidy.fromRow(Map<String, Object?> r) => TypeAdidy(
        id: r['id_type_adidy'] as int,
        nom: r['nom'] as String,
        unite: r['unite'] as String?,
        periodicite: r['periodicite'] as String,
        cible: (r['cible'] as num).toDouble(),
        pourMpiandry: r['pour'] == 'mpiandry',
        actif: r['actif'] == 1,
        cibleRepetee: r['cible_repetee'] == 1,
      );

  final int id;
  final String nom;
  final String? unite;

  /// 'journalier' / 'mensuel' / 'annuel' — affichage seulement.
  final String periodicite;
  final double cible;
  final bool pourMpiandry;
  final bool actif;

  /// Mensuel seulement : si vrai, [cible] n'est pas une somme annuelle
  /// cumulée mais une cible qui se répète identique chaque mois (ex. 1
  /// akoho/mois — janvier ne « complète » pas février, chaque mois compte
  /// seul). Faux par défaut : [cible] reste la somme annuelle cumulée (ex.
  /// 24 kg de vary, payés en plusieurs fois dans l'année).
  final bool cibleRepetee;
}

/// Les types d'adidy d'un Toby : chacun définit sa propre liste, sa propre
/// cible annuelle, pour les Mpiandry ou pour les Fiangonana.
class TypeAdidyService {
  TypeAdidyService(this.db);

  final DatabaseHelper db;

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  Future<TypeAdidy> create({
    required String nom,
    required String periodicite,
    required double cible,
    required bool pourMpiandry,
    String? unite,
    bool cibleRepetee = false,
  }) async {
    final name = nom.trim();
    if (name.isEmpty) throw const ScanException(Mg.adidyTypeNameRequired);
    if (!adidyPeriodicites.contains(periodicite)) {
      throw const ScanException(Mg.adidyPeriodiciteInvalid);
    }
    if (cible <= 0) throw const ScanException(Mg.adidyCibleInvalid);

    final id = await db.insertLocal('type_adidy', {
      'nom': name,
      'unite': _clean(unite),
      'periodicite': periodicite,
      'cible': cible,
      // une cible répétée n'a de sens que pour le mensuel.
      'cible_repetee': cibleRepetee && periodicite == 'mensuel' ? 1 : 0,
      'pour': pourMpiandry ? 'mpiandry' : 'fiangonana',
      'actif': 1,
    });
    return (await find(id))!;
  }

  Future<TypeAdidy?> find(int id) async {
    final database = await db.database;
    final rows = await database.query(
      'type_adidy',
      where: 'id_type_adidy = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : TypeAdidy.fromRow(rows.first);
  }

  /// [pourMpiandry] filtre par destinataire ; [activeOnly] (par défaut)
  /// n'affiche que les types encore actifs.
  Future<List<TypeAdidy>> list({
    required bool pourMpiandry,
    bool activeOnly = true,
  }) async {
    final database = await db.database;
    final where = ['pour = ?', if (activeOnly) 'actif = 1'].join(' AND ');
    final rows = await database.query(
      'type_adidy',
      where: where,
      whereArgs: [pourMpiandry ? 'mpiandry' : 'fiangonana'],
      orderBy: 'nom',
    );
    return rows.map(TypeAdidy.fromRow).toList();
  }

  /// Modifiable tant qu'aucun versement n'a encore été enregistré dessus —
  /// sinon changer la cible fausserait rétroactivement le statut « vita »
  /// de versements déjà faits.
  Future<bool> canEdit(int idTypeAdidy) async {
    final database = await db.database;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS n FROM adidy_versement WHERE id_type_adidy = ?',
      [idTypeAdidy],
    );
    return (rows.first['n'] as int) == 0;
  }

  /// Modifie un type pas encore utilisé. Remet la ligne à envoyer, même si
  /// elle avait déjà été synchronisée.
  Future<TypeAdidy> update({
    required int id,
    required String nom,
    required String periodicite,
    required double cible,
    String? unite,
    bool cibleRepetee = false,
  }) async {
    final name = nom.trim();
    if (name.isEmpty) throw const ScanException(Mg.adidyTypeNameRequired);
    if (!adidyPeriodicites.contains(periodicite)) {
      throw const ScanException(Mg.adidyPeriodiciteInvalid);
    }
    if (cible <= 0) throw const ScanException(Mg.adidyCibleInvalid);

    final database = await db.database;
    final changed = await database.rawUpdate('''
      UPDATE type_adidy SET
        nom = ?, unite = ?, periodicite = ?, cible = ?, cible_repetee = ?,
        is_synced = 0
      WHERE id_type_adidy = ?
        AND NOT EXISTS (
          SELECT 1 FROM adidy_versement WHERE id_type_adidy = type_adidy.id_type_adidy
        )
    ''', [
      name,
      _clean(unite),
      periodicite,
      cible,
      cibleRepetee && periodicite == 'mensuel' ? 1 : 0,
      id,
    ]);
    if (changed == 0) throw const ScanException(Mg.adidyTypeLocked);
    return (await find(id))!;
  }

  /// « Supprimer » un type ne l'efface jamais réellement (un versement déjà
  /// fait y fait référence, la contrainte en base l'empêcherait) : juste une
  /// désactivation — il disparaît des listes et du scan, mais son historique
  /// de versements reste intact et consultable.
  Future<void> deactivate(int id) async {
    final database = await db.database;
    await database.update(
      'type_adidy',
      {'actif': 0, 'is_synced': 0},
      where: 'id_type_adidy = ?',
      whereArgs: [id],
    );
  }
}
