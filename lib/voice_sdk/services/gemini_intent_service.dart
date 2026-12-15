import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/voice_command_model.dart';

/// Optional Gemini Flash JSON parser — requires a caller-supplied API key.
///
/// Falls back gracefully (returns null) when key is empty or the request fails.
class GeminiIntentService {
  GeminiIntentService({
    this.apiKey = '',
    this.model = 'gemini-2.0-flash',
    http.Client? client,
  }) : _client = client ?? http.Client();

  String apiKey;
  final String model;
  final http.Client _client;

  bool get isConfigured => apiKey.trim().isNotEmpty;

  static const _systemPrompt = '''
You convert spoken Hindi/English commands into ONE JSON object only (no markdown).
Schema:
{
  "intent": "SEARCH" | "ORDER" | "NAVIGATE" | "OPEN_APP" | "UNKNOWN",
  "targetApp": string|null,
  "query": string,
  "quantity": string|null
}
Rules:
- targetApp is a short app name when implied (swiggy, zomato, amazon, flipkart, youtube, maps, uber, ridesaathi) else null.
- ORDER = buy/order food or products; SEARCH = find/look up; NAVIGATE = go/directions; OPEN_APP = just open an app.
- Keep query concise (item, place, or search phrase).
''';

  Future<VoiceCommandModel?> parse(String rawText) async {
    final text = rawText.trim();
    if (!isConfigured || text.isEmpty) return null;

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      '$model:generateContent?key=${Uri.encodeQueryComponent(apiKey.trim())}',
    );

    try {
      final response = await _client
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': '$_systemPrompt\nUser said: "$text"'},
                  ],
                },
              ],
              'generationConfig': {
                'temperature': 0.1,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final body = jsonDecode(response.body);
      if (body is! Map) return null;
      final candidates = body['candidates'];
      if (candidates is! List || candidates.isEmpty) return null;
      final content = (candidates.first as Map)['content'];
      if (content is! Map) return null;
      final parts = content['parts'];
      if (parts is! List || parts.isEmpty) return null;
      final partText = (parts.first as Map)['text'] as String? ?? '';
      final cleaned = partText
          .replaceAll(RegExp(r'```json|```'), '')
          .trim();
      final map = jsonDecode(cleaned);
      if (map is! Map) return null;
      final modelCmd = VoiceCommandModel.fromJson(
        Map<String, dynamic>.from(map),
      );
      return VoiceCommandModel(
        intent: modelCmd.intent,
        targetApp: modelCmd.targetApp,
        query: modelCmd.query,
        quantity: modelCmd.quantity,
        rawText: text,
        confidence: 0.9,
      );
    } catch (_) {
      return null;
    }
  }

  void dispose() {
    _client.close();
  }
}
