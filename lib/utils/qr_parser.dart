import 'dart:convert';

import '../l10n/mg.dart';

class QrFormatException implements Exception {
  const QrFormatException(this.message);

  final String message;

  @override
  String toString() => message;
}

final _numCarteRe = RegExp(r'^\d+/\d+$');

/// Format d'un numéro de carte : `<Num_Sinoda>/<numéro>` (ex. `12/105`).
bool isValidNumCarte(String value) => _numCarteRe.hasMatch(value);

/// Extrait le `NumCarte` du QR des cartes de mpiandry.
///
/// Le QR est généré par le site web (MpiandryController::CartePNG) :
/// `base64(json({"base_code":"SaFiF","agent_code":<NumCarte>,"agent_name":"…"}))`.
/// Deux contrôles, comme dans l'app SaFiF : marqueur `base_code` puis format
/// du numéro de carte.
String parseMpiandryQr(String raw) {
  final data = _decode(raw);
  if (data is! Map || data['base_code'] != 'SaFiF') {
    throw const QrFormatException(Mg.qrUnknown);
  }
  final code = data['agent_code'];
  if (code is! String || !isValidNumCarte(code)) {
    throw const QrFormatException(Mg.cardNumberInvalid);
  }
  return code;
}

Object? _decode(String raw) {
  try {
    return jsonDecode(utf8.decode(base64.decode(base64.normalize(raw.trim()))));
  } catch (_) {
    throw const QrFormatException(Mg.qrUnknown);
  }
}
