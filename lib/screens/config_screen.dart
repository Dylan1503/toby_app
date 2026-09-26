import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/reference_sync_service.dart';
import '../widgets/big_button.dart';
import '../widgets/empty_message.dart';
import '../widgets/app_title.dart';
import 'download_screen.dart';

/// Premier lancement : choix du Toby de ce téléphone (une seule fois).
class ConfigScreen extends StatefulWidget {
  const ConfigScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<ConfigScreen> createState() => _ConfigScreenState();
}

class _ConfigScreenState extends State<ConfigScreen> {
  List<TobyInfo> _tobys = [];
  TobyInfo? _selected;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final tobys = await widget.services.reference.fetchTobyList();
      if (!mounted) return;
      setState(() {
        _tobys = tobys;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _continue() async {
    final toby = _selected;
    if (toby == null) return;
    await widget.services.reference.selectToby(toby);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
      builder: (_) => DownloadScreen(services: widget.services),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.chooseToby)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorView(message: _error!, onRetry: _load)
              : _tobys.isEmpty
                  ? const EmptyMessage(Mg.noToby)
                  : RadioGroup<TobyInfo>(
                      groupValue: _selected,
                      onChanged: (v) => setState(() => _selected = v),
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        children: [
                          for (final t in _tobys)
                            RadioListTile<TobyInfo>(
                              value: t,
                              title: Text(t.nom),
                              subtitle: Text(Mg.sinoda(t.nomSinoda, t.numSinoda)),
                            ),
                        ],
                      ),
                    ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BigButton(
            label: Mg.next,
            icon: Icons.arrow_forward,
            onPressed: _selected == null ? null : _continue,
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 24),
            BigButton(
              label: Mg.retry,
              icon: Icons.refresh,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
