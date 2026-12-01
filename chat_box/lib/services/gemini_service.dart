import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class GeminiService {
  String _apiKey;

  GeminiService({
    required String apiKey,
  }) : _apiKey = apiKey.trim();

  bool get hasApiKey => _apiKey.isNotEmpty;

  void setApiKey(String apiKey) {
    _apiKey = apiKey.trim();
  }

  final List<Map<String, dynamic>> _history = [];

  static const List<String> _models = [

    'gemini-3.5-flash-lite'
  ];

  static const Set<int> _retryableCodes = {429, 500, 503, 504};

  Future<http.Response> _postWithRetry(String model, String body) async {
    http.Response? response;

    for (var attempt = 0; attempt < 2; attempt++) {
      debugPrint('Gemini: modelo $model, intento ${attempt + 1}');

      try {
        response = await http
            .post(
              Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
              ),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': _apiKey,
              },
              body: body,
            )
            .timeout(const Duration(seconds: 45));
      } catch (e) {
        debugPrint('Gemini: fallo de red o timeout con $model: $e');
        response = null;
      }

      if (response != null) {
        debugPrint('Gemini: respuesta ${response.statusCode}');
        if (!_retryableCodes.contains(response.statusCode)) {
          return response;
        }
      }

      if (attempt < 1) {
        await Future.delayed(Duration(seconds: (attempt + 1) * 3));
      }
    }

    return response ??
        http.Response(
          '{"error": {"message": "Tiempo de espera agotado"}}',
          504,
        );
  }

  Future<String> sendMessage(String message) async {
    if (_apiKey.isEmpty) {
      throw Exception('No se configuró la API Key.');
    }

    final contents = [
      ..._history,
      {
        'role': 'user',
        'parts': [
          {'text': message}
        ]
      }
    ];

    final body = jsonEncode({'contents': contents});
    http.Response? response;

    for (final model in _models) {
      response = await _postWithRetry(model, body);
      if (response.statusCode == 200) break;

      if (!_retryableCodes.contains(response.statusCode)) break;
    }

    if (response == null || response.statusCode != 200) {
      final code = response?.statusCode;
      if (code != null && _retryableCodes.contains(code)) {
        throw Exception(
          'Los servidores de Gemini están saturados en este momento. Intenta de nuevo en unos segundos.',
        );
      }

      String detail = 'Error $code';
      if (response != null && response.body.isNotEmpty) {
        try {
          final errJson = jsonDecode(response.body);
          if (errJson['error']?['message'] != null) {
            detail = errJson['error']['message'];
          }
        } catch (_) {}
      }
      throw Exception(detail);
    }

    final data = jsonDecode(response.body);
    final candidates = data['candidates'] as List?;

    if (candidates == null || candidates.isEmpty) {
      throw Exception('Gemini no generó una respuesta.');
    }

    final parts = candidates.first['content']['parts'] as List;
    final answer = parts
        .where((part) => part['text'] != null)
        .map((part) => part['text'] as String)
        .join('\n');

    if (answer.isEmpty) {
      throw Exception('La respuesta de Gemini está vacía.');
    }

    _history.add({
      'role': 'user',
      'parts': [
        {'text': message}
      ]
    });

    _history.add({
      'role': 'model',
      'parts': [
        {'text': answer}
      ]
    });

    return answer;
  }

  void clearHistory() {
    _history.clear();
  }
}