import '../database/database_helper.dart';
import '../utils/dates.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Dépense du Toby. Date au format `YYYY-MM-DD` (jour local).
class Depense {
  const Depense({
    required this.id,
    required this.montant,
    required this.date,
    this.motif,
  });

  factory Depense.fromRow(Map<String, Object?> r) => Depense(
        id: r['id_depense'] as int,
        montant: (r['montant'] as num).toDouble(),
        motif: r['motif'] as String?,
        date: r['date'] as String,
      );

  final int id;
  final double montant;
  final String? motif;
  final String date;
}

/// Dépenses du Toby, saisies localement et à synchroniser.
class DepenseService {
  DepenseService(this.db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DatabaseHelper db;
  final DateTime Function() _clock;

  String today() => dayString(_clock());

  Future<Depense> create({
    required double montant,
    required DateTime date,
    String? motif,
  }) async {
    if (montant <= 0) throw const ScanException(Mg.financementMontantInvalid);
    final d = dayString(date);
    if (d.compareTo(today()) > 0) {
      throw const ScanException(Mg.adidyDateFuture);
    }
    final clean = motif?.trim();
    final cleanMotif = (clean == null || clean.isEmpty) ? null : clean;

    final id = await db.insertLocal('depense', {
      'montant': montant,
      'motif': cleanMotif,
      'date': d,
    });
    return Depense(id: id, montant: montant, motif: cleanMotif, date: d);
  }

  /// Les plus récentes d'abord.
  Future<List<Depense>> list() async {
    final database = await db.database;
    final rows =
        await database.query('depense', orderBy: 'date DESC, id_depense DESC');
    return rows.map(Depense.fromRow).toList();
  }
}
