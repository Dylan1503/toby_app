import '../l10n/mg.dart';
import '../services/formation_service.dart';
import 'scan_screen.dart';

/// Scan de présence à une formation : enregistrement immédiat (pas de
/// confirmation, pour enchaîner de nombreux participants) avec « Foano »
/// pendant quelques secondes. Un second scan le même jour est signalé sans
/// créer de doublon.
ScanHandler formationScanHandler(FormationService service, Formation formation) {
  return (context, numCarte) async {
    final r = await service.registerPresence(formation, numCarte);
    if (r.alreadyRecorded) {
      return ScanResult(Mg.alreadyToday(r.fullName));
    }
    return ScanResult(
      Mg.attendanceRecorded(r.fullName),
      undo: () => service.undo(r.id!),
    );
  };
}
