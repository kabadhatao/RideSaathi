import 'package:flutter/services.dart';

/// Dart side of `com.ridesaathi.app/voice_overlay` MethodChannel.
class FloatingVoiceBridge {
  static const channel = MethodChannel('com.ridesaathi.app/voice_overlay');

  static Future<bool> canDrawOverlays() async {
    try {
      final v = await channel.invokeMethod<bool>('canDrawOverlays');
      return v ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    try {
      await channel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<bool> startBubble() async {
    try {
      final v = await channel.invokeMethod<bool>('startBubble');
      return v ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopBubble() async {
    try {
      await channel.invokeMethod<void>('stopBubble');
    } catch (_) {}
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await channel.invokeMethod<void>('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<void> launchExternal({
    String? app,
    String? query,
  }) async {
    try {
      await channel.invokeMethod<void>('launchExternal', {
        'app': app,
        'query': query,
      });
    } catch (_) {}
  }

  /// Listen for transcripts from the system floating bubble.
  static void setMethodCallHandler(
    Future<dynamic> Function(MethodCall call)? handler,
  ) {
    channel.setMethodCallHandler(handler);
  }
}
