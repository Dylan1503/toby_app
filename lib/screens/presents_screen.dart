import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../utils/dates.dart';
import '../widgets/app_title.dart';
import '../widgets/empty_message.dart';
import 'presence_group_detail_screen.dart';

String _stamp(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Mpiandry du Toby : ceux qui sont là maintenant, et l'historique de tous les
/// séjours (entrée, sortie) avec un filtre par période.
class PresentsScreen extends StatefulWidget {
  const PresentsScreen({super.key, required this.presence});

  final PresenceService presence;

  @override
  State<PresentsScreen> createState() => _PresentsScreenState();
}

class _PresentsScreenState extends State<PresentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AppTitle(Mg.mpiandryTitle),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [Tab(text: Mg.tabNow), Tab(text: Mg.tabHistory)],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _NowTab(presence: widget.presence),
          _HistoryTab(presence: widget.presence),
        ],
      ),
    );
  }
}

/// Mpiandry actuellement présents (entrée sans sortie).
class _NowTab extends StatelessWidget {
  const _NowTab({required this.presence});

  final PresenceService presence;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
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
            final since = DateTime.tryParse('${r['date_entree']}')?.toLocal();
            final nomFiangonana = (r['nom_fiangonana'] as String?) ?? '';
            return ListTile(
              title: Text('${r['nom'] ?? ''} ${r['prenom'] ?? ''}'.trim()),
              subtitle: Text(
                nomFiangonana.isEmpty
                    ? Mg.presentCardSince(
                        '${r['num_carte']}',
                        since == null ? '${r['date_entree']}' : _stamp(since),
                      )
                    : '${Mg.presentCardSince(
                        '${r['num_carte']}',
                        since == null ? '${r['date_entree']}' : _stamp(since),
                      )}\n$nomFiangonana',
              ),
            );
          },
        );
      },
    );
  }
}

/// L'historique par groupes : « du 26 au 28 » avec la liste des mpiandry de ce
/// séjour, puis ceux qui les ont remplacés, etc. Un mpiandry arrivé pendant le
/// séjour des autres a son propre groupe, jusqu'à son départ.
class _HistoryTab extends StatefulWidget {
  const _HistoryTab({required this.presence});

  final PresenceService presence;

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  late final Future<List<PresenceGroup>> _future =
      widget.presence.historyGroups();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PresenceGroup>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final groups = snapshot.data ?? const [];
        if (groups.isEmpty) return const EmptyMessage(Mg.historyEmpty);
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: groups.length,
          itemBuilder: (_, i) => _GroupCard(groups[i]),
        );
      },
    );
  }
}

/// Un groupe, résumé en une ligne (dates + nombre de mpiandry) : la liste
/// des membres vit sur sa propre page (voir [PresenceGroupDetailScreen]),
/// pour ne pas tout déplier d'entrée sur l'historique — demandé en direct
/// le 2026-10-28.
class _GroupCard extends StatelessWidget {
  const _GroupCard(this.group);

  final PresenceGroup group;

  String get _title {
    final from = displayDay(group.entryDay);
    if (group.exitDay == null) return '$from → ${Mg.stayStill}';
    if (group.exitDay == group.entryDay) return from;
    return '$from → ${displayDay(group.exitDay!)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => PresenceGroupDetailScreen(group: group),
        )),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _title,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: group.isOngoing ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${group.members.length} mpiandry',
                style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
