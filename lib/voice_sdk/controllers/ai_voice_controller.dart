import 'package:flutter/foundation.dart';

import '../models/voice_command_model.dart';
import '../services/gemini_intent_service.dart';
import '../services/intent_parser_service.dart';
import '../services/voice_session.dart';

typedef VoiceSearchCallback = void Function(String query);
typedef VoiceOrderCallback = void Function(String item, String? qty);
typedef VoiceNavigateCallback = void Function(String destination);
typedef VoiceOpenAppCallback = void Function(String app);
typedef VoiceCommandModelCallback = void Function(VoiceCommandModel cmd);

/// High-level controller: listen → parse → route to plug-in callbacks.
class AiVoiceController extends ChangeNotifier {
  AiVoiceController({
    IntentParserService? parser,
    GeminiIntentService? gemini,
    this.useGemini = false,
    this.speakConfirmation = true,
  }) : _gemini = gemini ?? GeminiIntentService() {
    _parser = parser ?? IntentParserService(gemini: _gemini);
    _session = VoiceSession();
  }

  late final IntentParserService _parser;
  final GeminiIntentService _gemini;
  late final VoiceSession _session;

  bool useGemini;
  bool speakConfirmation;

  bool listening = false;
  bool _finishing = false;
  String transcript = '';
  VoiceCommandModel? lastCommand;

  VoiceSearchCallback? onSearch;
  VoiceOrderCallback? onOrder;
  VoiceNavigateCallback? onNavigate;
  VoiceOpenAppCallback? onOpenApp;
  VoiceCommandModelCallback? onCommand;

  String get geminiApiKey => _gemini.apiKey;

  set geminiApiKey(String value) => _gemini.apiKey = value;

  Future<void> toggleListen() async {
    if (listening) {
      await stop();
      return;
    }
    await listenAndDispatch();
  }

  /// Listen, parse with [IntentParserService], then fire callbacks.
  Future<void> listenAndDispatch() async {
    if (listening) {
      await stop();
      return;
    }

    transcript = 'Listening…';
    listening = true;
    _finishing = false;
    lastCommand = null;
    notifyListeners();

    await _session.startListening(
      parseRideIntents: false,
      onTranscript: (text, isFinal) {
        transcript = text.isEmpty ? 'Listening…' : text;
        notifyListeners();
        if (isFinal) {
          _finishWithText(text);
        }
      },
      onError: (msg) {
        listening = false;
        transcript = msg;
        notifyListeners();
      },
    );
  }

  Future<void> _finishWithText(String text) async {
    if (_finishing) return;
    _finishing = true;
    listening = false;
    final cmd = await _parser.parse(text, useGemini: useGemini);
    lastCommand = cmd;
    transcript = cmd.speakableSummary;
    notifyListeners();

    if (speakConfirmation) {
      await _session.speak(cmd.speakableSummary);
    }
    _dispatch(cmd);
    onCommand?.call(cmd);
  }

  void _dispatch(VoiceCommandModel cmd) {
    switch (cmd.intent) {
      case VoiceCommandIntent.search:
        onSearch?.call(cmd.query);
        break;
      case VoiceCommandIntent.order:
        onOrder?.call(cmd.query, cmd.quantity);
        break;
      case VoiceCommandIntent.navigate:
        onNavigate?.call(cmd.query);
        break;
      case VoiceCommandIntent.openApp:
        if (cmd.targetApp != null) onOpenApp?.call(cmd.targetApp!);
        break;
      case VoiceCommandIntent.unknown:
        break;
    }
  }

  /// Dispatch an already-known transcript (e.g. from Android overlay).
  Future<VoiceCommandModel> handleTranscript(
    String text, {
    bool? useGeminiOverride,
  }) async {
    final cmd = await _parser.parse(
      text,
      useGemini: useGeminiOverride ?? useGemini,
    );
    lastCommand = cmd;
    transcript = cmd.speakableSummary;
    notifyListeners();
    if (speakConfirmation) {
      await _session.speak(cmd.speakableSummary);
    }
    _dispatch(cmd);
    onCommand?.call(cmd);
    return cmd;
  }

  Future<void> stop() async {
    listening = false;
    await _session.stopListening();
    notifyListeners();
  }

  @override
  void dispose() {
    _session.dispose();
    _gemini.dispose();
    super.dispose();
  }
}
