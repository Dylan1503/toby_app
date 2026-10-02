import '../database/database_helper.dart';
import '../l10n/mg.dart';
import '../utils/dates.dart';
import 'presence_service.dart';

/// Dirigeant successif du Toby (Ray aman-dreny Toby). Historique : plusieurs
/// entrées dans le temps, chacune avec sa période de mandat. Sans date de
/// fin, le mandat est toujours en cours.
class DirigeantToby {
  const DirigeantToby({
    required this.id,
    required this.anarana,
    required this.dateDebut,
    this.fitandremana,
    this.contact,
    this.mpitandrina = false,
    this.mpiandry = false,
    this.dateFin,
  });

  factory DirigeantToby.fromRow(Map<String, Object?> r) => DirigeantToby(
        id: r['id_dirigeant'] as int,
        anarana: r['anarana'] as String,
        fitandremana: r['fitandremana'] as String?,
        contact: r['contact'] as String?,
        mpitandrina: r['mpitandrina'] == 1,
        mpiandry: r['mpiandry'] == 1,
        dateDebut: r['date_debut'] as String,
        dateFin: r['date_fin'] as String?,
      );

  final int id;
  final String anarana;

  /// Église d'origine (texte libre, comme pour Malade).
  final String? fitandremana;
  final String? contact;
  final bool mpitandrina;
  final bool mpiandry;
  final String dateDebut;
  final String? dateFin;

  bool get enCours => dateFin == null;
}

/// Historique des dirigeants (Ray aman-dreny Toby), local et à synchroniser.
/// Une même personne peut aussi être membre du Birao : les deux listes
/// n'ont aucun lien technique entre elles.
class DirigeantService {
  DirigeantService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  /// Les plus récents d'abord (date de début décroissante).
  Future<List<DirigeantToby>> list() async {
    final database = await db.database;
    final rows = await database.query(
      'dirigeant_toby',
      orderBy: 'date_debut DESC, id_dirigeant DESC',
    );
    return rows.map(DirigeantToby.fromRow).toList();
  }

  Future<DirigeantToby?> find(int id) async {
    final database = await db.database;
    final rows = await database.query(
      'dirigeant_toby',
      where: 'id_dirigeant = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : DirigeantToby.fromRow(rows.first);
  }

  Future<DirigeantToby> create({
    required String anarana,
    required DateTime dateDebut,
    String? fitandremana,
    String? contact,
    bool mpitandrina = false,
    bool mpiandry = false,
  }) async {
    final name = anarana.trim();
    if (name.isEmpty) throw const ScanException(Mg.leaderNameRequired);
    final debut = dayString(dateDebut);
    if (debut.compareTo(today()) > 0) {
      throw const ScanException(Mg.startDateFuture);
    }

    final id = await db.insertLocal('dirigeant_toby', {
      'anarana': name,
      'fitandremana': _clean(fitandremana),
      'contact': _clean(contact),
      'mpitandrina': mpitandrina ? 1 : 0,
      'mpiandry': mpiandry ? 1 : 0,
      'date_debut': debut,
    });
    return (await find(id))!;
  }

  /// Pose la date de fin de mandat (renseignée manuellement par le gérant).
  /// Remet la ligne à envoyer, même si elle avait déjà été synchronisée.
  Future<void> cloturer(DirigeantToby dirigeant, DateTime dateFin) async {
    final fin = dayString(dateFin);
    if (fin.compareTo(dirigeant.dateDebut) < 0) {
      throw ScanException(
        Mg.leaderEndBeforeStart(displayDay(dirigeant.dateDebut)),
      );
    }
    if (fin.compareTo(today()) > 0) {
      throw const ScanException(Mg.endDateFuture);
    }
    final database = await db.database;
    final changed = await database.update(
      'dirigeant_toby',
      {'date_fin': fin, 'is_synced': 0},
      where: 'id_dirigeant = ? AND date_fin IS NULL',
      whereArgs: [dirigeant.id],
    );
    if (changed == 0) throw const ScanException(Mg.endAlreadyRecorded);
  }
}
