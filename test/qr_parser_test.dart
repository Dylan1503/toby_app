import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:toby_app/utils/qr_parser.dart';

/// Reproduit le QR des cartes (MpiandryController::CartePNG côté Laravel).
String cardQr({String base = 'SaFiF', Object? code = '12/105'}) => base64Encode(
      utf8.encode(jsonEncode({
        'base_code': base,
        'agent_code': code,
        'agent_name': 'Rakoto Jean',
      })),
    );

void main() {
  test('extrait le numéro de carte d\'un QR valide', () {
    expect(parseMpiandryQr(cardQr()), '12/105');
  });

  test('accepte les espaces autour et les noms accentués', () {
    final raw = base64Encode(utf8.encode(jsonEncode({
      'base_code': 'SaFiF',
      'agent_code': '3/07',
      'agent_name': 'Ravelomanantsoa Rasoamanarivo Héritière',
    })));
    expect(parseMpiandryQr('  $raw\n'), '3/07');
  });

  test('refuse un QR d\'une autre application', () {
    expect(() => parseMpiandryQr(cardQr(base: 'Autre')),
        throwsA(isA<QrFormatException>()));
  });

  test('refuse un numéro de carte mal formé', () {
    for (final bad in ['123', '12/', '/5', 'ab/12', '12/5/6', '', 12]) {
      expect(() => parseMpiandryQr(cardQr(code: bad)),
          throwsA(isA<QrFormatException>()),
          reason: 'code: $bad');
    }
  });

  test('refuse du texte quelconque, du base64 non JSON et du JSON non objet',
      () {
    for (final raw in [
      'bonjour',
      base64Encode(utf8.encode('pas du json')),
      base64Encode(utf8.encode('[1,2]')),
      'https://exemple.mg',
      '',
    ]) {
      expect(() => parseMpiandryQr(raw), throwsA(isA<QrFormatException>()),
          reason: raw);
    }
  });

  test('isValidNumCarte', () {
    expect(isValidNumCarte('1/100'), isTrue);
    expect(isValidNumCarte('40/05'), isTrue);
    expect(isValidNumCarte('1/'), isFalse);
    expect(isValidNumCarte(' 1/100'), isFalse);
  });
}
