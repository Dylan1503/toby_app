import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/depense_service.dart';
import '../utils/dates.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'depense_form_screen.dart';

/// Dépenses du Toby, les plus récentes d'abord.
class DepenseScreen extends StatefulWidget {
  const DepenseScreen({super.key, required this.service});

  final DepenseService service;

  @override
  State<DepenseScreen> createState() => _DepenseScreenState();
}

class _DepenseScreenState extends State<DepenseScreen> {
  late Future<List<Depense>> _future = widget.service.list();

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    setState(() {
      _future = widget.service.list();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.depenseTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(DepenseFormScreen(service: widget.service)),
        label: const Text(Mg.newDepense),
      ),
      body: FutureBuilder<List<Depense>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) return const EmptyMessage(Mg.noDepenses);
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 110),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final d = rows[i];
              return ListTile(
                title: Text('${d.montant.toStringAsFixed(0)} Ar'),
                subtitle: Text(
                  d.motif == null
                      ? displayDay(d.date)
                      : '${displayDay(d.date)} · ${d.motif}',
                ),
              );
            },
          );
        },
      ),
    );
  }
}
