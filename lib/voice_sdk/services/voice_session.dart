import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/voice_command.dart';
import 'ride_intent_parser.dart';

typedef VoiceTranscriptCallback = void Function(String text, bool isFinal);
typedef VoiceCommandCallback = void Function(VoiceCommand command);
typedef VoiceErrorCallback = void Function(String message);

/// Speech + TTS session used by mic widgets. Safe to dispose.
class VoiceSession {
  VoiceSession({
    RideIntentParser? parser,
    this.allowExternal = false,
  }) : _parser = parser ?? const RideIntentParser();

  final RideIntentParser _parser;
  final bool allowExternal;

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _speechReady = false;
  bool _disposed = false;
  bool listening = false;
  String partialText = '';

  Future<bool> ensureReady() async {
    if (_disposed) return false;
    final mic = await Permission.microphone.request();
    if (!mic.isGranted) return false;

    if (!_speechReady) {
      _speechReady = await _speech.initialize(
        onError: (e) {
          listening = false;
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            listening = false;
          }
        },
      );
      await _tts.setLanguage('en-IN');
      await _tts.setSpeechRate(0.48);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.05);
    }
    return _speechReady;
  }

  Future<void> startListening({
    required VoiceTranscriptCallback onTranscript,
    VoiceCommandCallback? onCommand,
    VoiceErrorCallback? onError,
    bool parseRideIntents = true,
  }) async {
    if (_disposed) return;
    final ok = await ensureReady();
    if (!ok) {
      onError?.call('Microphone permission required');
      return;
    }
    if (listening) return;

    partialText = '';
    listening = true;
    await _speech.listen(
      onResult: (result) {
        if (_disposed) return;
        partialText = result.recognizedWords;
        onTranscript(partialText, result.finalResult);
        if (result.finalResult) {
          listening = false;
          if (parseRideIntents && onCommand != null) {
            final cmd = _parser.parse(
              partialText,
              allowExternal: allowExternal,
            );
            onCommand(cmd);
          }
        }
      },
      listenOptions: SpeechListenOptions(
        listenMode: ListenMode.confirmation,
        cancelOnError: true,
        partialResults: true,
        localeId: 'en_IN',
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> stopListening() async {
    if (!listening) return;
    listening = false;
    await _speech.stop();
  }

  Future<void> speak(String text) async {
    if (_disposed || text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> dispose() async {
    _disposed = true;
    listening = false;
    try {
      await _speech.cancel();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
