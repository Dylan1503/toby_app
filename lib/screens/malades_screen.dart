import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/malade_service.dart';
import '../utils/dates.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'malade_detail_screen.dart';
import 'malade_form_screen.dart';

/// Liste des malades : présents par défaut, ou sortis, ou tous.
class MaladesScreen extends StatefulWidget {
  const MaladesScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<MaladesScreen> createState() => _MaladesScreenState();
}

enum _Filter { presents, sortis, tous }

class _MaladesScreenState extends State<MaladesScreen> {
  _Filter _filter = _Filter.presents;
  final _query = TextEditingController();
  late Future<List<Malade>> _future = _load();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<List<Malade>> _load() => widget.services.malade.list(
        present: switch (_filter) {
          _Filter.presents => true,
          _Filter.sortis => false,
          _Filter.tous => null,
        },
      );

  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  /// Filtre côté écran : la liste des malades d'un Toby reste petite et est
  /// déjà chargée en mémoire, pas besoin d'une requête SQL par frappe.
  List<Malade> _filtered(List<Malade> malades) {
    final q = _query.text.trim().toLowerCase();
    if (q.isEmpty) return malades;
    return malades.where((m) => m.nom.toLowerCase().contains(q)).toList();
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.services.malade;
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.sick)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(MaladeFormScreen(service: service)),
        label: const Text(Mg.newSick),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: TextField(
              controller: _query,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: Mg.sickSearchHint,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final f in _Filter.values)
                    ChoiceChip(
                      label: Text(switch (f) {
                        _Filter.presents => Mg.filterPresent,
                        _Filter.sortis => Mg.filterExited,
                        _Filter.tous => Mg.filterAll,
                      }),
                      // couleur explicite : lisible qu'il soit choisi ou non
                      labelStyle: TextStyle(
                        fontSize: 18,
                        fontWeight: _filter == f ? FontWeight.w700 : null,
                        color: _filter == f
                            ? Theme.of(context).colorScheme.onPrimary
                            : Theme.of(context).colorScheme.onSurface,
                      ),
                      selected: _filter == f,
                      // le fond plein suffit à montrer le choix ; sans crochet,
                      // les trois filtres tiennent sur une ligne
                      showCheckmark: false,
                      onSelected: (_) {
                        _filter = f;
                        _reload();
                      },
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Malade>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final malades = _filtered(snapshot.data ?? const []);
                if (malades.isEmpty) return const EmptyMessage(Mg.noSick);
                return ListView.separated(
                  padding: const EdgeInsets.only(bottom: 110),
                  itemCount: malades.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final m = malades[i];
                    final stay = m.isPresent
                        ? Mg.arrivedOn(displayDay(m.dateEntree))
                        : Mg.stayedFromTo(
                            displayDay(m.dateEntree),
                            displayDay(m.dateSortie!),
                          );
                    return ListTile(
                      title: Text(m.nom),
                      subtitle: Text(
                        '${m.age == null ? '' : '${Mg.ageYears(m.age!)} · '}$stay',
                      ),
                      onTap: () => _open(MaladeDetailScreen(
                        service: service,
                        entreeFinanciere: widget.services.entreeFinanciere,
                        maladeId: m.id,
                      )),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
