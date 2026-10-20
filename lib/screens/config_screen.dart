import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../services/reference_sync_service.dart';
import '../widgets/big_button.dart';
import '../widgets/empty_message.dart';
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          // En-tête bleu marine à fond incurvé : verset, logo, bienvenue —
          // seul le fond de l'écran de choix du Toby (premier lancement)
          // reprend cet habillage, pas le reste de l'application.
          Container(
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(48),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                child: Column(
                  children: [
                    Text(
                      Mg.welcomeVerse,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        fontWeight: FontWeight.w600,
                        color: scheme.onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                    const SizedBox(height: 20),
                    ClipOval(
                      child: Image.asset(
                        'assets/images/logo_safif.png',
                        width: 150,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      Mg.welcome,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: scheme.onPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      Mg.chooseToby,
                      style: TextStyle(
                        fontSize: 17,
                        color: scheme.onPrimary.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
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
                                    subtitle:
                                        Text(Mg.sinoda(t.nomSinoda, t.numSinoda)),
                                  ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: BigButton(
            label: Mg.next,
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
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
