import 'package:flutter/services.dart';

/// Dart bridge for system-wide floating AI agent.
///
/// Primary channel: `com.aivoice.agent/automation`
/// Legacy alias methods kept for RideSaathi Profile toggle.
class FloatingVoiceBridge {
  static const channel = MethodChannel('com.aivoice.agent/automation');

  static Future<Map<String, bool>> checkPermissions() async {
    try {
      final raw = await channel.invokeMethod<dynamic>('checkPermissions');
      if (raw is Map) {
        return {
          'microphone': raw['microphone'] == true,
          'overlay': raw['overlay'] == true,
          'accessibility': raw['accessibility'] == true,
        };
      }
    } catch (_) {}
    return {
      'microphone': false,
      'overlay': await canDrawOverlays(),
      'accessibility': false,
    };
  }

  static Future<bool> canDrawOverlays() async {
    try {
      final map = await checkPermissions();
      return map['overlay'] ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> requestOverlayPermission() async {
    try {
      await channel.invokeMethod<void>('requestOverlayPermission');
    } catch (_) {}
  }

  static Future<void> openAccessibilitySettings() async {
    try {
      await channel.invokeMethod<void>('openAccessibilitySettings');
    } catch (_) {}
  }

  static Future<bool> startBubble() async => startFloatingBubble();

  static Future<bool> startFloatingBubble() async {
    try {
      final v = await channel.invokeMethod<bool>('startFloatingBubble');
      return v ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopBubble() async => stopFloatingBubble();

  static Future<void> stopFloatingBubble() async {
    try {
      await channel.invokeMethod<void>('stopFloatingBubble');
    } catch (_) {}
  }

  static Future<bool> isBubbleRunning() async {
    try {
      final v = await channel.invokeMethod<bool>('isBubbleRunning');
      return v ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> executeExternalCommand({
    String? targetApp,
    String action = 'search',
    String query = '',
  }) async {
    try {
      await channel.invokeMethod<void>('executeExternalCommand', {
        'targetApp': targetApp,
        'action': action,
        'query': query,
      });
    } catch (_) {}
  }

  static Future<void> launchExternal({
    String? app,
    String? query,
  }) async {
    await executeExternalCommand(
      targetApp: app,
      action: 'search',
      query: query ?? '',
    );
  }

  static void setMethodCallHandler(
    Future<dynamic> Function(MethodCall call)? handler,
  ) {
    channel.setMethodCallHandler(handler);
  }
}
