/// Plug-and-play voice intent model — copy with `voice_sdk/` into any Flutter app.
enum VoiceCommandIntent {
  search,
  order,
  navigate,
  openApp,
  unknown,
}

/// Parsed voice command for in-app SDK + system-wide automation.
class VoiceCommandModel {
  const VoiceCommandModel({
    required this.intent,
    this.targetApp,
    this.query = '',
    this.quantity,
    this.rawText = '',
    this.confidence = 0.0,
  });

  final VoiceCommandIntent intent;

  /// App hint: `swiggy`, `zomato`, `amazon`, `flipkart`, `youtube`, …
  final String? targetApp;

  /// Search / destination / item text.
  final String query;

  /// Optional order quantity ("2", "ek", …).
  final String? quantity;

  final String rawText;
  final double confidence;

  bool get hasQuery => query.trim().isNotEmpty;

  String get speakableSummary {
    switch (intent) {
      case VoiceCommandIntent.search:
        return hasQuery
            ? 'Searching ${targetApp ?? ''} $query'.trim()
            : 'Opening search';
      case VoiceCommandIntent.order:
        final qty = quantity == null || quantity!.isEmpty ? '' : '$quantity ';
        return hasQuery ? 'Ordering $qty$query' : 'Ready to order';
      case VoiceCommandIntent.navigate:
        return hasQuery ? 'Navigating to $query' : 'Opening navigation';
      case VoiceCommandIntent.openApp:
        return 'Opening ${targetApp ?? 'app'}';
      case VoiceCommandIntent.unknown:
        return "Sorry, I didn't catch that";
    }
  }

  Map<String, dynamic> toJson() => {
        'intent': intent.name.toUpperCase() == 'OPENAPP'
            ? 'OPEN_APP'
            : intent.name.toUpperCase(),
        'targetApp': targetApp,
        'query': query,
        'quantity': quantity,
        'rawText': rawText,
        'confidence': confidence,
      };

  factory VoiceCommandModel.fromJson(Map<String, dynamic> json) {
    final rawIntent = (json['intent'] as String? ?? 'UNKNOWN')
        .trim()
        .toUpperCase()
        .replaceAll('-', '_');
    final intent = switch (rawIntent) {
      'SEARCH' => VoiceCommandIntent.search,
      'ORDER' => VoiceCommandIntent.order,
      'NAVIGATE' || 'NAV' => VoiceCommandIntent.navigate,
      'OPEN_APP' || 'OPENAPP' || 'OPEN' => VoiceCommandIntent.openApp,
      _ => VoiceCommandIntent.unknown,
    };
    return VoiceCommandModel(
      intent: intent,
      targetApp: json['targetApp'] as String?,
      query: (json['query'] as String? ?? '').trim(),
      quantity: json['quantity'] as String?,
      rawText: (json['rawText'] as String? ?? '').trim(),
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.8,
    );
  }
}
