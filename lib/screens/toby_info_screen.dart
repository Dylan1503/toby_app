import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/app_title.dart';
import 'birao_screen.dart';
import 'dirigeants_screen.dart';
import 'tantara_screen.dart';
import 'toby_photo_screen.dart';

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
          const Center(
            child: Image(
              image: AssetImage('assets/images/logo_fjkm.png'),
              height: 110,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.historyTitle),
              onTap: () => open(TantaraScreen(service: services.tantara)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.bureauTitle),
              onTap: () => open(BiraoScreen(service: services.birao)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.leadersTitle),
              onTap: () => open(DirigeantsScreen(service: services.dirigeant)),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              title: const Text(Mg.photosTitle),
              onTap: () => open(TobyPhotoScreen(service: services.tobyPhoto)),
            ),
          ),
        ],
      ),
    );
  }
}
