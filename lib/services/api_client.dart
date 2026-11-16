import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../l10n/mg.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Erreur passagère (5xx) : déclenche une nouvelle tentative.
class _Retryable implements Exception {
  _Retryable(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Client vers l'API Laravel. Le serveur est lent et instable : délai
/// d'attente long et nouvelles tentatives espacées sur les erreurs réseau
/// et 5xx. Les erreurs 4xx (ex. 401 clé invalide) ne sont jamais retentées.
class ApiClient {
  ApiClient({
    http.Client? client,
    this.baseUrl = ApiConfig.baseUrl,
    this.apiKey = ApiConfig.apiKey,
    this.timeout = const Duration(seconds: 60),
    this.retryDelays = const [
      Duration(seconds: 2),
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 20),
    ],
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final String apiKey;
  final Duration timeout;
  final List<Duration> retryDelays;

  Future<Map<String, dynamic>> getJson(
    String path, [
    Map<String, String>? query,
  ]) {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    return _sendWithRetry(() => _client.get(uri, headers: _headers()));
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, Object?> body,
  ) {
    final uri = Uri.parse('$baseUrl$path');
    return _sendWithRetry(() => _client.post(
          uri,
          headers: _headers(json: true),
          body: jsonEncode(body),
        ));
  }

  /// Envoi d'un fichier (ex. une photo du Toby) en `multipart/form-data`,
  /// avec les mêmes champs texte que [postJson] enverrait en JSON. [field]
  /// est le nom du champ fichier attendu côté serveur.
  Future<Map<String, dynamic>> postFile(
    String path, {
    required String field,
    required File file,
    Map<String, String> fields = const {},
  }) {
    final uri = Uri.parse('$baseUrl$path');
    return _sendWithRetry(() async {
      final request = http.MultipartRequest('POST', uri)
        ..headers.addAll(_headers())
        ..fields.addAll(fields)
        ..files.add(await http.MultipartFile.fromPath(field, file.path));
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    });
  }

  Map<String, String> _headers({bool json = false}) => {
        'X-API-Key': apiKey,
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
      };

  Future<Map<String, dynamic>> _sendWithRetry(
    Future<http.Response> Function() send,
  ) async {
    if (apiKey.isEmpty) {
      throw ApiException(Mg.apiKeyMissing);
    }

    for (var attempt = 0;; attempt++) {
      try {
        final res = await send().timeout(timeout);

        if (res.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(res.bodyBytes));
          if (decoded is! Map<String, dynamic>) {
            throw const FormatException('Réponse inattendue');
          }
          return decoded;
        }
        if (res.statusCode >= 500) {
          throw _Retryable('Erreur serveur ${res.statusCode}');
        }
        throw ApiException(
          res.statusCode == 401
              ? Mg.accessDenied
              : Mg.requestError(res.statusCode),
          statusCode: res.statusCode,
        );
      } catch (e) {
        if (e is ApiException) rethrow;
        final retryable = e is _Retryable ||
            e is TimeoutException ||
            e is SocketException ||
            e is http.ClientException ||
            e is FormatException;
        if (!retryable || attempt >= retryDelays.length) {
          throw ApiException(Mg.unreachable);
        }
        await Future<void>.delayed(retryDelays[attempt]);
      }
    }
  }
}
