import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/api_client.dart';
import '../services/sync_service.dart';
import '../widgets/app_title.dart';
import '../widgets/big_button.dart';
import '../widgets/empty_message.dart';

/// Envoi manuel des données saisies vers le serveur, avec l'historique des
/// tentatives (date, statut, nombre d'essais).
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key, required this.service});

  final SyncService service;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late Future<int> _pending = widget.service.countPending();
  late Future<List<Map<String, Object?>>> _history = widget.service.history();
  bool _sending = false;
  String? _error;

  void _reload() {
    setState(() {
      _pending = widget.service.countPending();
      _history = widget.service.history();
    });
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sent = await widget.service.push();
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(Mg.syncSuccess(sent)),
          duration: const Duration(seconds: 5),
        ));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
      _reload();
    } catch (e) {
      setState(() => _error = Mg.unexpected(e));
      _reload();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  static String _stamp(String? iso) {
    if (iso == null) return '';
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  static String _statusLabel(String statut) => switch (statut) {
        'Envoye' => Mg.statusSent,
        'Echec' => Mg.statusFailed,
        _ => Mg.statusPending,
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.syncTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FutureBuilder<int>(
            future: _pending,
            builder: (context, snapshot) {
              final n = snapshot.data;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: (n ?? 1) > 0
                          ? scheme.primaryContainer
                          : scheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      snapshot.connectionState != ConnectionState.done
                          ? ' '
                          : n == 0
                              ? Mg.syncUpToDate
                              : Mg.syncPending(n!),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_sending)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(minHeight: 8),
                    )
                  else
                    BigButton(
                      label: Mg.send,
                      icon: Icons.cloud_upload,
                      onPressed: (n ?? 0) > 0 ? _send : null,
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: scheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    BigButton(
                      label: Mg.retry,
                      icon: Icons.refresh,
                      filled: false,
                      onPressed: _send,
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(Mg.syncHistory,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const Divider(height: 20),
          FutureBuilder<List<Map<String, Object?>>>(
            future: _history,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data ?? const [];
              if (rows.isEmpty) return const EmptyMessage(Mg.syncNoHistory);
              return Column(
                children: [
                  for (final r in rows)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(_stamp(r['date_creation_locale'] as String?)),
                        subtitle: Text(
                          r['statut'] == 'Envoye'
                              ? _stamp(r['date_envoi_serveur'] as String?)
                              : Mg.attemptCount(r['nombre_tentatives'] as int),
                        ),
                        trailing: Text(
                          _statusLabel(r['statut'] as String),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: switch (r['statut']) {
                              'Envoye' => Colors.green[700],
                              'Echec' => scheme.error,
                              _ => scheme.onSurfaceVariant,
                            },
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
