import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/home_tile.dart';
import '../widgets/app_title.dart';
import 'biens_screen.dart';
import 'formations_screen.dart';
import 'malades_screen.dart';
import 'presence_scan.dart';
import 'presents_screen.dart';
import 'scan_screen.dart';
import 'sync_screen.dart';
import 'toby_info_screen.dart';

/// Accueil : de grandes tuiles avec icône, une par activité.
/// Les autres modules (adidy, finances, envoi) viendront s'y ajouter.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<int> _presentCount = _loadCount();
  late Future<int> _pendingSync = widget.services.sync.countPending();

  Future<int> _loadCount() async =>
      (await widget.services.presence.currentlyPresent()).length;

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    setState(() {
      _presentCount = _loadCount();
      _pendingSync = widget.services.sync.countPending();
    });
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    // La hauteur des tuiles suit la taille du texte pour ne rien couper.
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return Scaffold(
      appBar: AppBar(title: AppTitle(services.settings.nomToby ?? Mg.appName)),
      body: FutureBuilder<int>(
        future: _presentCount,
        builder: (context, presentSnapshot) {
          return FutureBuilder<int>(
            future: _pendingSync,
            builder: (context, snapshot) {
              final tiles = <Widget>[
                HomeTile(
                  icon: Icons.qr_code_scanner,
                  label: Mg.scanCard,
                  highlighted: true,
                  onTap: () => _open(ScanScreen(
                    title: Mg.scanCard,
                    onCode: presenceScanHandler(services.presence),
                  )),
                ),
                HomeTile(
                  icon: Icons.groups,
                  label: Mg.presentNow,
                  count: presentSnapshot.data,
                  onTap: () =>
                      _open(PresentsScreen(presence: services.presence)),
                ),
                HomeTile(
                  icon: Icons.school,
                  label: Mg.trainings,
                  onTap: () => _open(FormationsScreen(services: services)),
                ),
                HomeTile(
                  icon: Icons.local_hospital,
                  label: Mg.sick,
                  onTap: () => _open(MaladesScreen(services: services)),
                ),
                HomeTile(
                  icon: Icons.inventory_2,
                  label: Mg.goods,
                  onTap: () => _open(BiensScreen(services: services)),
                ),
                HomeTile(
                  icon: Icons.info_outline,
                  label: Mg.aboutToby,
                  onTap: () => _open(TobyInfoScreen(services: services)),
                ),
                HomeTile(
                  icon: Icons.cloud_upload,
                  label: Mg.send,
                  // 0 masqué : pas d'affichage encombrant quand tout est envoyé
                  count: (snapshot.data ?? 0) > 0 ? snapshot.data : null,
                  onTap: () => _open(SyncScreen(service: services.sync)),
                ),
              ];
              return GridView.count(
                crossAxisCount: 2,
                padding: const EdgeInsets.all(16),
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                childAspectRatio: 1.0 / (1.05 + (scale - 1.0) * 0.6),
                children: tiles,
              );
            },
          );
        },
      ),
    );
  }
}
