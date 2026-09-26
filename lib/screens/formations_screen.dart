import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/formation_service.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'formation_detail_screen.dart';
import 'formation_form_screen.dart';

/// Liste des formations du Toby, la plus récente d'abord.
class FormationsScreen extends StatefulWidget {
  const FormationsScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<FormationsScreen> createState() => _FormationsScreenState();
}

class _FormationsScreenState extends State<FormationsScreen> {
  late Future<List<Formation>> _future = widget.services.formation.list();

  void _reload() {
    setState(() {
      _future = widget.services.formation.list();
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.services.formation;
    final today = service.today();
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.trainings)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(FormationFormScreen(service: service)),
        icon: const Icon(Icons.add, size: 30),
        label: const Text(Mg.newTraining),
      ),
      body: FutureBuilder<List<Formation>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final formations = snapshot.data ?? const [];
          if (formations.isEmpty) return const EmptyMessage(Mg.noTrainings);
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 110),
            itemCount: formations.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final f = formations[i];
              final days = f.dateDebut == f.dateFin
                  ? Mg.onDay(FormationService.display(f.dateDebut))
                  : Mg.fromTo(
                      FormationService.display(f.dateDebut),
                      FormationService.display(f.dateFin),
                    );
              final scheme = Theme.of(context).colorScheme;
              return ListTile(
                title: Text(f.titre),
                // « En cours » sous les dates, et non en pastille à droite : à
                // droite elle écrasait le titre sur un téléphone.
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$days · ${Mg.attendanceCount(f.presenceCount)}'),
                    if (f.isOngoingOn(today))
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
                          Mg.ongoing,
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
                onTap: () => _open(
                  FormationDetailScreen(services: widget.services, formation: f),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
