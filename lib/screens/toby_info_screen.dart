import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/app_title.dart';
import 'birao_screen.dart';
import 'dirigeants_screen.dart';
import 'tantara_screen.dart';

/// Menu d'accès aux trois fiches d'identité du Toby : son histoire, son
/// bureau actuel, et ses dirigeants successifs.
class TobyInfoScreen extends StatelessWidget {
  const TobyInfoScreen({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    Future<void> open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.aboutToby)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.menu_book, size: 32),
              title: const Text(Mg.historyTitle),
              trailing: const Icon(Icons.chevron_right, size: 30),
              onTap: () => open(TantaraScreen(service: services.tantara)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.groups_2, size: 32),
              title: const Text(Mg.bureauTitle),
              trailing: const Icon(Icons.chevron_right, size: 30),
              onTap: () => open(BiraoScreen(service: services.birao)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.history_edu, size: 32),
              title: const Text(Mg.leadersTitle),
              trailing: const Icon(Icons.chevron_right, size: 30),
              onTap: () => open(DirigeantsScreen(service: services.dirigeant)),
            ),
          ),
        ],
      ),
    );
  }
}
