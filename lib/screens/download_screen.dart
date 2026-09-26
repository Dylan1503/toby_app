import 'package:flutter/material.dart';

import '../app_services.dart';
import '../l10n/mg.dart';
import '../widgets/big_button.dart';
import '../widgets/app_title.dart';
import 'home_screen.dart';

/// Téléchargement unique des données de référence, reprenable.
class DownloadScreen extends StatefulWidget {
  const DownloadScreen({super.key, required this.services});

  final AppServices services;

  @override
  State<DownloadScreen> createState() => _DownloadScreenState();
}

class _DownloadScreenState extends State<DownloadScreen> {
  int _mpiandry = 0;
  int _fiangonana = 0;
  bool _running = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    setState(() {
      _running = true;
      _error = null;
    });
    try {
      await widget.services.reference.downloadReference(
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
      Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => HomeScreen(services: widget.services),
      ));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _running = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const big = TextStyle(fontSize: 22, fontWeight: FontWeight.w600);
    return Scaffold(
      appBar: AppBar(title: const AppTitle(Mg.downloadTitle)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              Mg.downloadInfo,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19),
            ),
            const SizedBox(height: 32),
            if (_running) const LinearProgressIndicator(minHeight: 10),
            const SizedBox(height: 32),
            Text(Mg.mpiandryCount(_mpiandry),
                textAlign: TextAlign.center, style: big),
            const SizedBox(height: 8),
            Text(Mg.fiangonanaCount(_fiangonana),
                textAlign: TextAlign.center, style: big),
            if (_error != null) ...[
              const SizedBox(height: 32),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
              const SizedBox(height: 16),
              BigButton(
                label: Mg.resume,
                icon: Icons.refresh,
                onPressed: _start,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
