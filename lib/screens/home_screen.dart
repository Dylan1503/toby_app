import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/home_tile.dart';
import '../widgets/app_title.dart';
import 'adidy_home_screen.dart';
import 'biens_screen.dart';
import 'financement_home_screen.dart';
import 'formations_screen.dart';
import 'malades_screen.dart';
import 'presence_scan.dart';
import 'presents_screen.dart';
import 'refresh_reference_screen.dart';
import 'scan_screen.dart';
import 'sync_screen.dart';
import 'toby_info_screen.dart';

/// Accueil : bandeau avec verset et logo, puis les tuiles d'usage
/// quotidien. Le menu latéral (logo + nom du Toby en en-tête) regroupe ce
/// qui est plus occasionnel : identité du Toby, envoi, rafraîchissement.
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
    final scheme = Theme.of(context).colorScheme;
    // La hauteur des tuiles suit la taille du texte pour ne rien couper.
    final scale = MediaQuery.textScalerOf(context).scale(1);

    return Scaffold(
      appBar: AppBar(title: AppTitle(services.settings.nomToby ?? Mg.appName)),
      drawer: _buildDrawer(context),
      body: FutureBuilder<int>(
        future: _presentCount,
        builder: (context, presentSnapshot) {
          return FutureBuilder<int>(
            future: _pendingSync,
            builder: (context, snapshot) {
              final tiles = <Widget>[
                HomeTile(
                  label: Mg.scanCard,
                  highlighted: true,
                  onTap: () => _open(ScanScreen(
                    title: Mg.scanCard,
                    onCode: presenceScanHandler(services.presence),
                  )),
                ),
                HomeTile(
                  label: Mg.presentNow,
                  count: presentSnapshot.data,
                  onTap: () =>
                      _open(PresentsScreen(presence: services.presence)),
                ),
                HomeTile(
                  label: Mg.trainings,
                  onTap: () => _open(FormationsScreen(services: services)),
                ),
                HomeTile(
                  label: Mg.sick,
                  onTap: () => _open(MaladesScreen(services: services)),
                ),
                HomeTile(
                  label: Mg.goods,
                  onTap: () => _open(BiensScreen(services: services)),
                ),
                HomeTile(
                  label: Mg.adidyTitle,
                  onTap: () => _open(AdidyHomeScreen(services: services)),
                ),
                HomeTile(
                  label: Mg.financement,
                  onTap: () => _open(FinancementHomeScreen(services: services)),
                ),
              ];
              return ListView(
                padding: EdgeInsets.zero,
                children: [
                  _Hero(scheme: scheme),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.0 / (1.05 + (scale - 1.0) * 0.6),
                      children: tiles,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final services = widget.services;
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  ClipOval(
                    child: Image.asset(
                      'assets/images/logo_safif.png',
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      services.settings.nomToby ?? Mg.appName,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.info_outline, size: 28),
              title: const Text(Mg.aboutToby),
              onTap: () {
                Navigator.pop(context);
                _open(TobyInfoScreen(services: services));
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_upload, size: 28),
              title: const Text(Mg.send),
              trailing: FutureBuilder<int>(
                future: _pendingSync,
                builder: (context, snapshot) {
                  final n = snapshot.data ?? 0;
                  if (n == 0) return const SizedBox.shrink();
                  return _CountBadge(n);
                },
              ),
              onTap: () {
                Navigator.pop(context);
                _open(SyncScreen(
                  service: services.sync,
                  restore: services.restore,
                ));
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_sync, size: 28),
              title: const Text(Mg.refreshTitle),
              onTap: () {
                Navigator.pop(context);
                _open(RefreshReferenceScreen(services: services));
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Bandeau d'accueil : verset, logo SAFIF, mot de bienvenue.
class _Hero extends StatelessWidget {
  const _Hero({required this.scheme});

  final ColorScheme scheme;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      child: Column(
        children: [
          Text(
            Mg.welcomeVerse,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w600,
              color: scheme.onPrimary.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 14),
          ClipOval(
            child: Image.asset(
              'assets/images/logo_safif.png',
              width: 84,
              height: 84,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            Mg.welcome,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: scheme.onPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Petit badge rond avec un nombre, utilisé dans le menu latéral.
class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: scheme.onPrimaryContainer,
        ),
      ),
    );
  }
}
