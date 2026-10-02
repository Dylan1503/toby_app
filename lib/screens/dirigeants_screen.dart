import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/dirigeant_service.dart';
import '../utils/dates.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'dirigeant_detail_screen.dart';
import 'dirigeant_form_screen.dart';

/// Historique des dirigeants successifs du Toby (Ray aman-dreny Toby).
class DirigeantsScreen extends StatefulWidget {
  const DirigeantsScreen({super.key, required this.service});

  final DirigeantService service;

  @override
  State<DirigeantsScreen> createState() => _DirigeantsScreenState();
}

class _DirigeantsScreenState extends State<DirigeantsScreen> {
  late Future<List<DirigeantToby>> _future = widget.service.list();

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) {
      setState(() {
        _future = widget.service.list();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.leadersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(DirigeantFormScreen(service: widget.service)),
        icon: const Icon(Icons.person_add, size: 30),
        label: const Text(Mg.newLeader),
      ),
      body: FutureBuilder<List<DirigeantToby>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final dirigeants = snapshot.data ?? const [];
          if (dirigeants.isEmpty) return const EmptyMessage(Mg.noLeaders);
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 110, top: 8),
            itemCount: dirigeants.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final d = dirigeants[i];
              final scheme = Theme.of(context).colorScheme;
              return ListTile(
                title: Text(d.anarana),
                // Un Chip ou tout widget large dans `trailing` écrase la
                // largeur du titre/sous-titre : le badge va donc sous le
                // texte, dans la colonne du sous-titre (comme formations_screen).
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.enCours
                          ? Mg.ledSince(displayDay(d.dateDebut))
                          : Mg.ledFromTo(
                              displayDay(d.dateDebut),
                              displayDay(d.dateFin!),
                            ),
                    ),
                    if (d.enCours)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          Mg.stillInOffice,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right, size: 30),
                onTap: () => _open(DirigeantDetailScreen(
                  service: widget.service,
                  dirigeantId: d.id,
                )),
              );
            },
          );
        },
      ),
    );
  }
}
