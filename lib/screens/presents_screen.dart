import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';

/// Mpiandry actuellement présents dans le Toby (entrée sans sortie).
class PresentsScreen extends StatelessWidget {
  const PresentsScreen({super.key, required this.presence});

  final PresenceService presence;

  static String _format(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.presentsTitle)),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: presence.currentlyPresent(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) return const EmptyMessage(Mg.nonePresent);
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = rows[i];
              return ListTile(
                title: Text('${r['nom'] ?? ''} ${r['prenom'] ?? ''}'.trim()),
                subtitle: Text(Mg.presentCardSince(
                  '${r['num_carte']}',
                  _format(r['date_entree'] as String),
                )),
              );
            },
          );
        },
      ),
    );
  }
}
