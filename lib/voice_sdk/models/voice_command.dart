/// Plug-and-play voice intent model — no RideSaathi imports.
enum VoiceIntent {
  searchRide,
  instantRide,
  publishRide,
  openTab,
  externalAction,
  unknown,
}

/// Parsed voice command returned by [RideIntentParser].
class VoiceCommand {
  const VoiceCommand({
    required this.intent,
    this.rawText = '',
    this.destination,
    this.origin,
    this.vehicleType,
    this.tab,
    this.externalApp,
    this.externalQuery,
    this.confidence = 0.0,
  });

  final VoiceIntent intent;
  final String rawText;

  /// Going-to city / landmark.
  final String? destination;

  /// Leaving-from city / landmark (optional).
  final String? origin;

  /// `car` | `bike` | `all` | `instant` | null
  final String? vehicleType;

  /// `rides` | `profile` | `instant` | `search` | `publish` | `inbox`
  final String? tab;

  /// Target package/app hint for system-wide EXTERNAL_ACTION.
  final String? externalApp;

  /// Query to inject / search in another app.
  final String? externalQuery;

  final double confidence;

  bool get hasDestination =>
      destination != null && destination!.trim().isNotEmpty;

  String get speakableSummary {
    switch (intent) {
      case VoiceIntent.searchRide:
        final v = vehicleType == null || vehicleType == 'all'
            ? 'rides'
            : '$vehicleType rides';
        return hasDestination
            ? 'Searching $v to $destination'
            : 'Opening search';
      case VoiceIntent.instantRide:
        return hasDestination
            ? 'Finding instant rides to $destination'
            : 'Opening Instant search';
      case VoiceIntent.publishRide:
        return hasDestination
            ? 'Opening publish for $destination'
            : 'Opening publish ride';
      case VoiceIntent.openTab:
        return 'Opening ${tab ?? 'home'}';
      case VoiceIntent.externalAction:
        return externalQuery == null
            ? 'Opening ${externalApp ?? 'app'}'
            : 'Searching $externalQuery';
      case VoiceIntent.unknown:
        return "Sorry, I didn't catch that";
    }
  }

  Map<String, dynamic> toJson() => {
        'intent': intent.name,
        'rawText': rawText,
        'destination': destination,
        'origin': origin,
        'vehicleType': vehicleType,
        'tab': tab,
        'externalApp': externalApp,
        'externalQuery': externalQuery,
        'confidence': confidence,
      };
}
