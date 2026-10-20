import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'adidy_fiangonana_screen.dart';

/// Recherche d'une Fiangonana par nom (pas de QR code pour une Fiangonana),
/// limitée au Sinoda de ce Toby, pour ouvrir sa fiche adidy.
class AdidyFiangonanaSearchScreen extends StatefulWidget {
  const AdidyFiangonanaSearchScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<AdidyFiangonanaSearchScreen> createState() =>
      _AdidyFiangonanaSearchScreenState();
}

class _AdidyFiangonanaSearchScreenState
    extends State<AdidyFiangonanaSearchScreen> {
  final _query = TextEditingController();
  Future<List<Map<String, Object?>>>? _results;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search(String q) {
    setState(() {
      _results = q.trim().isEmpty
          ? null
          : widget.services.adidy.searchFiangonana(
              q,
              numSinoda: widget.services.settings.numSinoda ?? 0,
            );
    });
  }

  String _label(Map<String, Object?> row) =>
      (row['nom_fiangonana'] as String?) ?? (row['nom'] as String? ?? '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.adidyFiangonanaTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _query,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: Mg.adidyFiangonanaSearchHint,
              ),
              onChanged: _search,
            ),
          ),
          Expanded(
            child: _results == null
                ? const EmptyMessage(Mg.adidyFiangonanaSearchEmpty)
                : FutureBuilder<List<Map<String, Object?>>>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final rows = snapshot.data ?? const [];
                      if (rows.isEmpty) {
                        return const EmptyMessage(Mg.noFiangonanaFound);
                      }
                      return ListView.separated(
                        itemCount: rows.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final r = rows[i];
                          return ListTile(
                            title: Text(_label(r)),
                            onTap: () =>
                                Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => AdidyFiangonanaScreen(
                                adidy: widget.services.adidy,
                                idFiangonana: r['id_fiangonana'] as int,
                                fullName: _label(r),
                              ),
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
