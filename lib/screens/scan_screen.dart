import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/mg.dart';
import '../services/presence_service.dart';
import '../utils/qr_parser.dart';
import '../widgets/appbar_text_action.dart';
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
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 500,
  );

  /// Vrai pendant qu'un scan est traité : ignore les nouvelles détections.
  bool _busy = false;

  /// Court délai après chaque scan pour ne pas relire la même carte.
  DateTime _ignoreUntil = DateTime.fromMillisecondsSinceEpoch(0);

  /// Résultat affiché en bandeau en bas de l'écran (remplace un `SnackBar` :
  /// au-dessus de l'aperçu caméra — un `SurfaceView` natif hors du pipeline
  /// de rendu normal de Flutter — un `SnackBar` reste parfois bloqué à
  /// l'écran indéfiniment sur ce téléphone, son minuteur de fermeture ne se
  /// déclenchant jamais tant qu'aucun geste n'arrive ailleurs à l'écran ;
  /// reproduit et diagnostiqué sur le téléphone de test le 2026-10-26 — deux
  /// correctifs côté caméra (couper puis reprendre la capture, réduire la
  /// vitesse d'analyse) n'ont rien changé, donc le souci n'est pas la charge
  /// de la caméra mais le `SnackBar` lui-même. Un bandeau ordinaire, fermé
  /// par `setState` comme le reste de l'écran (déjà fiable : compteurs,
  /// listes…), contourne le problème plutôt que d'en dépendre.
  String? _resultText;
  bool _resultIsError = false;
  Future<void> Function()? _resultUndo;
  Timer? _resultTimer;

  @override
  void dispose() {
    _resultTimer?.cancel();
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
    final undo = result.undo;
    _showResult(
      result.message,
      undo: undo == null
          ? null
          : () async {
              await undo();
              _showResult(Mg.undone);
            },
    );
  }

  void _error(String text) {
    HapticFeedback.heavyImpact();
    _showResult(text, isError: true);
  }

  void _showResult(String text, {bool isError = false, Future<void> Function()? undo}) {
    if (!mounted) return;
    _resultTimer?.cancel();
    setState(() {
      _resultText = text;
      _resultIsError = isError;
      _resultUndo = undo;
    });
    _resultTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) setState(() => _resultText = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: AppTitle(widget.title),
        // La saisie manuelle a son propre bouton, bien visible, sous la
        // caméra (voir plus bas) ; seule la lampe torche reste ici, faute
        // d'autre contrôle pour elle.
        actions: [
          AppBarTextAction(label: Mg.torch, onPressed: _controller.toggleTorch),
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
                if (_resultText != null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: _ResultBanner(
                      text: _resultText!,
                      isError: _resultIsError,
                      undoLabel: _resultUndo == null ? null : Mg.undo,
                      onUndo: _resultUndo,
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

/// Reprend l'apparence du `SnackBarThemeData` (voir `theme.dart`) sans
/// utiliser `SnackBar`/`ScaffoldMessenger` — voir le commentaire sur
/// `_resultText` dans [_ScanScreenState] pour pourquoi.
class _ResultBanner extends StatelessWidget {
  const _ResultBanner({
    required this.text,
    required this.isError,
    this.undoLabel,
    this.onUndo,
  });

  final String text;
  final bool isError;
  final String? undoLabel;
  final Future<void> Function()? onUndo;

  @override
  Widget build(BuildContext context) {
    final snackTheme = Theme.of(context).snackBarTheme;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: isError ? scheme.error : snackTheme.backgroundColor,
      elevation: 6,
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: snackTheme.contentTextStyle
                    ?.copyWith(color: isError ? scheme.onError : null),
              ),
            ),
            if (undoLabel != null && onUndo != null)
              TextButton(
                onPressed: onUndo,
                child: Text(
                  undoLabel!,
                  style: TextStyle(color: snackTheme.actionTextColor),
                ),
              ),
          ],
        ),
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
