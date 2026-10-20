import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/reference_sync_service.dart';
import '../widgets/big_button.dart';
import '../widgets/info_row.dart';
import '../widgets/app_title.dart';

/// Actualisation incrémentale des mpiandry/fiangonana : ne retélécharge que
/// les lignes nouvelles ou modifiées depuis la dernière fois (`updated_at`
/// côté serveur), contrairement au téléchargement initial qui prend tout.
class RefreshReferenceScreen extends StatefulWidget {
  const RefreshReferenceScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<RefreshReferenceScreen> createState() =>
      _RefreshReferenceScreenState();
}

class _RefreshReferenceScreenState extends State<RefreshReferenceScreen> {
  bool _running = false;
  String? _error;
  RefreshResult? _result;
  int _mpiandry = 0;
  int _fiangonana = 0;

  Future<void> _refresh() async {
    setState(() {
      _running = true;
      _error = null;
      _result = null;
    });
    try {
      final result = await widget.services.reference.refreshReference(
        onProgress: (table, count) {
          if (!mounted) return;
          setState(() {
            if (table == 'mpiandry') {
              _mpiandry = count;
            } else {
              _fiangonana = count;
            }
          });
        },
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _running = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = Mg.unexpected(e);
        _running = false;
      });
    }
  }

  String _lastRefresh(String table) {
    final raw = widget.services.settings.lastRefreshAt(table);
    return raw == null ? Mg.refreshNever : Mg.refreshLastDone(raw);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.refreshTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            Mg.refreshInfo,
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 16),
          InfoRow(Mg.refreshMpiandryLabel, _lastRefresh('mpiandry')),
          InfoRow(Mg.refreshFiangonanaLabel, _lastRefresh('fiangonana')),
          const SizedBox(height: 16),
          if (_running) ...[
            const LinearProgressIndicator(minHeight: 10),
            const SizedBox(height: 16),
            Text(Mg.refreshInProgress, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              Mg.mpiandryCount(_mpiandry),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            Text(
              Mg.fiangonanaCount(_fiangonana),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
          ],
          if (_result != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                Mg.refreshDone(_result!.total),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (_error != null) ...[
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
          ],
          BigButton(
            label: Mg.refreshAction,
            onPressed: _running ? null : _refresh,
          ),
        ],
      ),
    );
  }
}
