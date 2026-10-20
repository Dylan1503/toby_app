import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/app_title.dart';
import 'adidy_fiangonana_search.dart';
import 'adidy_mpiandry_scan.dart';
import 'adidy_types_screen.dart';
import 'scan_screen.dart';

/// Menu Adidy : gérer les types configurés pour ce Toby, ou scanner un
/// Mpiandry pour enregistrer un versement.
class AdidyHomeScreen extends StatelessWidget {
  const AdidyHomeScreen({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    Future<void> open(Widget screen) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));

    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.adidyTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.adidyScanTitle),
              onTap: () => open(ScanScreen(
                title: Mg.adidyScanTitle,
                onCode: adidyMpiandryScanHandler(services.presence, services.adidy),
              )),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.adidyFiangonanaTitle),
              onTap: () =>
                  open(AdidyFiangonanaSearchScreen(services: services)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.adidyTypes),
              onTap: () => open(AdidyTypesScreen(service: services.typeAdidy)),
            ),
          ),
        ],
      ),
    );
  }
}
