import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../utils/qr_parser.dart';
import '../widgets/big_button.dart';
import '../widgets/app_title.dart';

/// Résultat affiché après un scan réussi ; [undo] ajoute un bouton « Foano ».
class ScanResult {
  const ScanResult(this.message, {this.undo});

  final String message;
  final Future<void> Function()? undo;
}

/// Traite un numéro de carte (lu au QR ou saisi). Renvoie le résultat à
/// afficher, ou null si l'utilisateur a annulé ; lève [ScanException] pour
/// une erreur à afficher en rouge.
typedef ScanHandler = Future<ScanResult?> Function(
  BuildContext context,
  String numCarte,
);

/// Caméra + saisie manuelle de secours, commune à tous les modules qui
/// identifient un mpiandry par sa carte (présence, formations…).
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.title, required this.onCode});

  final String title;
  final ScanHandler onCode;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  /// Vrai pendant qu'un scan est traité : ignore les nouvelles détections.
  bool _busy = false;

  /// Court délai après chaque scan pour ne pas relire la même carte.
  DateTime _ignoreUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || DateTime.now().isBefore(_ignoreUntil)) return;
    final raw = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (raw == null) return;
    await _handle(() => parseMpiandryQr(raw));
  }

  Future<void> _manualEntry() async {
    if (_busy) return;
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _ManualEntryDialog(),
    );
    if (code == null) return;
    await _handle(() => code);
  }

  /// Numéro de carte → traitement du module → message.
  Future<void> _handle(String Function() numCarte) async {
    setState(() => _busy = true);
    try {
      final result = await widget.onCode(context, numCarte());
      if (result != null) {
        HapticFeedback.mediumImpact();
        _message(result);
      }
    } on QrFormatException catch (e) {
      _error(e.message);
    } on ScanException catch (e) {
      _error(e.message);
    } catch (e) {
      _error(Mg.unexpected(e));
    } finally {
      _ignoreUntil = DateTime.now().add(const Duration(milliseconds: 1500));
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(ScanResult result) {
    if (!mounted) return;
    final undo = result.undo;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(result.message),
        duration: const Duration(seconds: 7),
        action: undo == null
            ? null
            : SnackBarAction(
                label: Mg.undo,
                onPressed: () async {
                  await undo();
                  _snack(Mg.undone);
                },
              ),
      ));
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _error(String text) {
    HapticFeedback.heavyImpact();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 7),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(widget.title),
        actions: [
          IconButton(
            tooltip: Mg.typeNumber,
            icon: const Icon(Icons.keyboard),
            onPressed: _manualEntry,
          ),
          IconButton(
            tooltip: Mg.torch,
            icon: const Icon(Icons.flashlight_on),
            onPressed: _controller.toggleTorch,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: MobileScanner(
                    controller: _controller,
                    onDetect: _onDetect,
                    errorBuilder: (context, error, child) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          Mg.cameraUnavailable(error.errorCode.name),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                    ),
                  ),
                ),
                // Cadre de visée : où placer le QR code (sans effet sur la lecture)
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 4),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Consigne et bouton bien visibles, plus explicites que les icônes du haut
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      Mg.scanHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 19),
                    ),
                    const SizedBox(height: 12),
                    BigButton(
                      label: Mg.typeNumber,
                      icon: Icons.keyboard,
                      filled: false,
                      onPressed: _manualEntry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualEntryDialog extends StatefulWidget {
  const _ManualEntryDialog();

  @override
  State<_ManualEntryDialog> createState() => _ManualEntryDialogState();
}

class _ManualEntryDialogState extends State<_ManualEntryDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _text.text.trim();
    if (!isValidNumCarte(value)) {
      setState(() => _error = Mg.cardNumberFormat);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(Mg.cardNumber),
      content: TextField(
        controller: _text,
        autofocus: true,
        // clavier avec chiffres et « / » ; les autres caractères sont refusés
        keyboardType: TextInputType.datetime,
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9/]'))],
        style: const TextStyle(fontSize: 24),
        decoration: InputDecoration(
          hintText: Mg.cardNumberExample,
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(Mg.cancel),
        ),
        FilledButton(onPressed: _submit, child: const Text(Mg.ok)),
      ],
    );
  }
}
