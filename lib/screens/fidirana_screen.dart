import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/entree_financiere_service.dart';
import '../utils/dates.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'fidirana_form_screen.dart';

/// Rentrées libres (dons, cotisations...), pas liées à un malade — les plus
/// récentes d'abord. Pas de catégorie à créer au préalable : juste montant,
/// motif et qui a donné, comme pour une dépense.
class FidiranaScreen extends StatefulWidget {
  const FidiranaScreen({super.key, required this.service});

  final EntreeFinanciereService service;

  @override
  State<FidiranaScreen> createState() => _FidiranaScreenState();
}

class _FidiranaScreenState extends State<FidiranaScreen> {
  late Future<List<Map<String, Object?>>> _future = widget.service.listFidirana();

  Future<void> _open(Widget screen) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => screen));
    if (!mounted) return;
    setState(() {
      _future = widget.service.listFidirana();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.fidiranaTitle)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(FidiranaFormScreen(service: widget.service)),
        label: const Text(Mg.newFidirana),
      ),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snapshot.data ?? const [];
          if (rows.isEmpty) return const EmptyMessage(Mg.noFidirana);
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 110),
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final r = rows[i];
              final montant = (r['montant'] as num).toStringAsFixed(0);
              // Adidy en argent : pas de nom/motif saisis, on affiche le type
              // et qui a payé (lus par jointure, voir `listFidirana`).
              final adidyType = r['adidy_type'] as String?;
              final nom = (r['nom'] ?? r['adidy_payeur']) as String?;
              final motif = adidyType != null
                  ? Mg.fidiranaAdidy(adidyType)
                  : r['motif'] as String?;
              final subtitle = [
                displayDay(r['date'] as String),
                if (motif != null) motif,
                if (nom != null && nom.isNotEmpty) nom,
              ].join(' · ');
              return ListTile(
                title: Text('$montant Ar'),
                subtitle: Text(subtitle),
              );
            },
          );
        },
      ),
    );
  }
}
