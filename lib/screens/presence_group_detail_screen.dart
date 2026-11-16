import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/app_title.dart';

/// Les mpiandry d'un même séjour (voir [PresenceGroup]) : même contenu que
/// l'ancienne carte dépliée de l'historique, désormais sur sa propre page —
/// demandé en direct le 2026-10-28 pour alléger la liste de l'historique,
/// qui ne montre plus que les dates (et combien de mpiandry).
class PresenceGroupDetailScreen extends StatelessWidget {
  const PresenceGroupDetailScreen({super.key, required this.group});

  final PresenceGroup group;

  static String _time(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.hour)}:${two(d.minute)}';
  }

  String get _title {
    final from = displayDay(group.entryDay);
    if (group.exitDay == null) return '$from → ${Mg.stayStill}';
    if (group.exitDay == group.entryDay) return from;
    return '$from → ${displayDay(group.exitDay!)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: AppTitle(_title)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: group.members.length,
        separatorBuilder: (_, __) => const Divider(height: 24),
        itemBuilder: (_, i) {
          final m = group.members[i];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.fullName,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
              ),
              if (m.nomFiangonana.isNotEmpty)
                Text(
                  m.nomFiangonana,
                  style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
                ),
              Text(
                '${Mg.card(m.numCarte)} · ${_time(m.entree)} → '
                '${m.sortie == null ? Mg.stayStill : _time(m.sortie!)}',
                style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
              ),
            ],
          );
        },
      ),
    );
  }
}
