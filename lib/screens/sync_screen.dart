import 'package:flutter/material.dart';

import '../l10n/mg.dart';
import '../services/api_client.dart';
import '../services/restore_service.dart';
import '../services/sync_service.dart';
import '../widgets/app_title.dart';
import '../widgets/big_button.dart';
import '../widgets/empty_message.dart';

/// Envoi manuel des données saisies vers le serveur, avec l'historique des
/// tentatives (date, statut, nombre d'essais), et la restauration — pour
/// un téléphone neuf — de ce que ce Toby a déjà envoyé.
class SyncScreen extends StatefulWidget {
  const SyncScreen({super.key, required this.service, required this.restore});

  final SyncService service;
  final RestoreService restore;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  late Future<int> _pending = widget.service.countPending();
  late Future<List<Map<String, Object?>>> _history = widget.service.history();
  bool _sending = false;
  bool _restoring = false;
  String? _error;
  // Alefa et Restaurer peuvent chacun échouer : on retient laquelle des deux
  // actions relancer avec « Andramo indray », pas toujours Alefa.
  VoidCallback? _retry;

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
      _retry = null;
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
      setState(() {
        _error = e.message;
        _retry = _send;
      });
      _reload();
    } catch (e) {
      setState(() {
        _error = Mg.unexpected(e);
        _retry = _send;
      });
      _reload();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _confirmRestore() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Mg.restoreConfirmTitle),
        content: const Text(Mg.restoreConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Mg.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Mg.ok),
          ),
        ],
      ),
    );
    if (confirmed == true) _restore();
  }

  Future<void> _restore() async {
    setState(() {
      _restoring = true;
      _error = null;
      _retry = null;
    });
    try {
      final restored = await widget.restore.restore();
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(Mg.restoreSuccess(restored)),
          duration: const Duration(seconds: 5),
        ));
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _retry = _restore;
      });
    } catch (e) {
      setState(() {
        _error = Mg.unexpected(e);
        _retry = _restore;
      });
    } finally {
      if (mounted) setState(() => _restoring = false);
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
                      filled: false,
                      onPressed: _retry,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (_restoring)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(minHeight: 8),
                    )
                  else
                    BigButton(
                      label: Mg.restoreButton,
                      icon: Icons.cloud_download,
                      filled: false,
                      onPressed: _sending ? null : _confirmRestore,
                    ),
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
