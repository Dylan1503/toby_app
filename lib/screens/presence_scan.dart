import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../widgets/big_button.dart';
import 'scan_screen.dart';

/// Scan de présence d'un mpiandry dans le Toby : confirmation puis entrée
/// ou sortie selon son état.
ScanHandler presenceScanHandler(PresenceService presence) {
  return (context, numCarte) async {
    final scan = await presence.lookup(numCarte);
    if (!context.mounted) return null;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ResultSheet(scan: scan),
    );
    if (confirmed != true) return null;
    if (scan.isPresent) {
      await presence.checkOut(scan);
      return ScanResult(Mg.exitRecorded(scan.fullName));
    }
    await presence.checkIn(scan);
    return ScanResult(Mg.entryRecorded(scan.fullName));
  };
}

class _ResultSheet extends StatelessWidget {
  const _ResultSheet({required this.scan});

  final MpiandryScan scan;

  static String _format(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final since = scan.presentSince;
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              scan.fullName,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              '${Mg.card(scan.numCarte)}'
              '${scan.nomFiangonana.isEmpty ? '' : ' · ${scan.nomFiangonana}'}',
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: scan.isPresent
                    ? scheme.primaryContainer
                    : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                scan.isPresent
                    ? (since == null
                        ? Mg.filterPresent
                        : Mg.presentSince(_format(since)))
                    : Mg.absent,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 24),
            BigButton(
              label: scan.isPresent ? Mg.recordExit : Mg.recordEntry,
              icon: scan.isPresent ? Icons.logout : Icons.login,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: 12),
            BigButton(
              label: Mg.cancel,
              filled: false,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
  }
}
