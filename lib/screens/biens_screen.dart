import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/bien_service.dart';
import '../utils/dates.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'bien_detail_screen.dart';
import 'bien_form_screen.dart';

/// Biens du Toby : deux onglets, permanents et non permanents (dons).
class BiensScreen extends StatefulWidget {
  const BiensScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<BiensScreen> createState() => _BiensScreenState();
}

class _BiensScreenState extends State<BiensScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late Future<List<Bien>> _permanents = _load(true);
  late Future<List<Bien>> _nonPermanents = _load(false);

  Future<List<Bien>> _load(bool permanent) =>
      widget.services.bien.list(permanent: permanent);

  void _reload() {
    setState(() {
      _permanents = _load(true);
      _nonPermanents = _load(false);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.services.bien;
    return Scaffold(
      appBar: AppBar(
        title: const AppTitle(Mg.goods),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: Mg.permanent), Tab(text: Mg.nonPermanent)],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        // l'onglet actif détermine le type de bien créé
        onPressed: () => _open(BienFormScreen(
          service: service,
          permanent: _tabs.index == 0,
        )),
        icon: const Icon(Icons.add, size: 30),
        label: const Text(Mg.newGood),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _BienList(
            future: _permanents,
            emptyText: Mg.noPermanentGoods,
            subtitle: (b) => b.date == null
                ? Mg.acquisitionUnknown
                : Mg.acquiredOn(displayDay(b.date!)),
            onTap: (b) => _open(BienDetailScreen(service: service, bien: b)),
          ),
          _BienList(
            future: _nonPermanents,
            emptyText: Mg.noNonPermanentGoods,
            subtitle: (b) {
              final donor = b.nomDonateur == null ? '' : '${b.nomDonateur} · ';
              return b.isRepris
                  ? '$donor${Mg.returnedOn(displayDay(b.dateSortie!))}'
                  : '$donor${Mg.enteredOn(displayDay(b.date!))}';
            },
            onTap: (b) => _open(BienDetailScreen(service: service, bien: b)),
          ),
        ],
      ),
    );
  }
}

class _BienList extends StatelessWidget {
  const _BienList({
    required this.future,
    required this.emptyText,
    required this.subtitle,
    required this.onTap,
  });

  final Future<List<Bien>> future;
  final String emptyText;
  final String Function(Bien) subtitle;
  final void Function(Bien) onTap;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Bien>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final biens = snapshot.data ?? const [];
        if (biens.isEmpty) return EmptyMessage(emptyText);
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 110),
          itemCount: biens.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) => ListTile(
            title: Text(biens[i].nom),
            subtitle: Text(subtitle(biens[i])),
            trailing: const Icon(Icons.chevron_right, size: 30),
            onTap: () => onTap(biens[i]),
          ),
        );
      },
    );
  }
}
