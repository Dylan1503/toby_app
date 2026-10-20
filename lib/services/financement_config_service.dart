import '../database/database_helper.dart';
import 'presence_service.dart';
import '../l10n/mg.dart';

/// Montants que ce Toby fait payer aux malades — les deux facultatifs, pour
/// les Toby qui ne font payer ni loyer ni droit d'admission.
class FinancementConfig {
  const FinancementConfig({this.montantLoyerMensuel, this.montantDroitAdmission});

  factory FinancementConfig.fromRow(Map<String, Object?> r) => FinancementConfig(
        montantLoyerMensuel: (r['montant_loyer_mensuel'] as num?)?.toDouble(),
        montantDroitAdmission: (r['montant_droit_admission'] as num?)?.toDouble(),
      );

  final double? montantLoyerMensuel;
  final double? montantDroitAdmission;

  bool get actif => montantLoyerMensuel != null || montantDroitAdmission != null;
}

/// Fiche unique de configuration Financement du Toby, locale et à
/// synchroniser (même principe que `TantaraService`).
class FinancementConfigService {
  FinancementConfigService(this.db);

  final DatabaseHelper db;

  Future<FinancementConfig?> get() async {
    final database = await db.database;
    final rows = await database.query('financement_config', limit: 1);
    return rows.isEmpty ? null : FinancementConfig.fromRow(rows.first);
  }

  /// Crée la fiche si elle n'existe pas encore, sinon met à jour la ligne
  /// unique existante (et la remet à envoyer).
  Future<FinancementConfig> save({
    double? montantLoyerMensuel,
    double? montantDroitAdmission,
  }) async {
    if (montantLoyerMensuel != null && montantLoyerMensuel <= 0) {
      throw const ScanException(Mg.financementMontantInvalid);
    }
    if (montantDroitAdmission != null && montantDroitAdmission <= 0) {
      throw const ScanException(Mg.financementMontantInvalid);
    }
    final database = await db.database;
    final existing = await database.query('financement_config', limit: 1);
    final values = {
      'montant_loyer_mensuel': montantLoyerMensuel,
      'montant_droit_admission': montantDroitAdmission,
    };
    if (existing.isEmpty) {
      await db.insertLocal('financement_config', values);
    } else {
      await database.update(
        'financement_config',
        {...values, 'is_synced': 0},
        where: 'id_config = ?',
        whereArgs: [existing.first['id_config']],
      );
    }
    return (await get())!;
  }
}
