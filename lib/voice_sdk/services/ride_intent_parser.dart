import '../models/voice_command.dart';

/// Fast zero-cost Hinglish + English offline parser for ride voice commands.
///
/// Copy this file with the rest of `voice_sdk/` into any Flutter app —
/// no network / paid NLP required.
class RideIntentParser {
  const RideIntentParser();

  static const _cities = <String>[
    'saket',
    'noida',
    'delhi',
    'new delhi',
    'gurugram',
    'gurgaon',
    'jaipur',
    'mumbai',
    'pune',
    'bengaluru',
    'bangalore',
    'hyderabad',
    'chennai',
    'kolkata',
    'chandigarh',
    'ahmedabad',
    'connaught place',
    'cp',
    'cyber hub',
    'dwarka',
    'karol bagh',
    'india gate',
    'airport',
    'igia',
    'nehru place',
    'lajpat nagar',
    'hauz khas',
    'vasant kunj',
    'south extension',
    'rajouri garden',
    'mayur vihar',
    'indiranagar',
    'koramangala',
    'whitefield',
    'andheri',
    'bandra',
    'powai',
    'salt lake',
    'sector 18',
    'infosys',
  ];

  VoiceCommand parse(String raw, {bool allowExternal = false}) {
    final text = _norm(raw);
    if (text.isEmpty) {
      return VoiceCommand(intent: VoiceIntent.unknown, rawText: raw);
    }

    if (allowExternal) {
      final external = _parseExternal(text, raw);
      if (external != null) return external;
    }

    final tab = _parseOpenTab(text, raw);
    if (tab != null) return tab;

    final publish = _parsePublish(text, raw);
    if (publish != null) return publish;

    final instant = _parseInstant(text, raw);
    if (instant != null) return instant;

    final search = _parseSearch(text, raw);
    if (search != null) return search;

    // Fallback: if a known place is spoken alone → search ride there.
    final place = _extractPlace(text);
    if (place != null) {
      return VoiceCommand(
        intent: VoiceIntent.searchRide,
        rawText: raw,
        destination: place,
        vehicleType: _extractVehicle(text) ?? 'all',
        confidence: 0.55,
      );
    }

    return VoiceCommand(
      intent: VoiceIntent.unknown,
      rawText: raw,
      confidence: 0.1,
    );
  }

  VoiceCommand? _parseOpenTab(String text, String raw) {
    if (_hasAny(text, [
      'my rides',
      'your rides',
      'mere rides',
      'show rides',
      'open rides',
      'rides dikhao',
      'booking',
      'bookings',
    ])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'rides',
        confidence: 0.9,
      );
    }
    if (_hasAny(text, ['profile', 'account', 'mera profile', 'open profile'])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'profile',
        confidence: 0.9,
      );
    }
    if (_hasAny(text, ['inbox', 'messages', 'chats', 'chat kholo'])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'inbox',
        confidence: 0.85,
      );
    }
    if (_hasAny(text, ['publish tab', 'offer ride', 'open publish'])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'publish',
        confidence: 0.8,
      );
    }
    if (_hasAny(text, ['open search', 'search screen', 'explore', 'home'])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'search',
        confidence: 0.8,
      );
    }
    if (_hasAny(text, ['open instant', 'instant tab', 'instant mode'])) {
      return VoiceCommand(
        intent: VoiceIntent.openTab,
        rawText: raw,
        tab: 'instant',
        confidence: 0.85,
      );
    }
    return null;
  }

  VoiceCommand? _parsePublish(String text, String raw) {
    final isPublish = _hasAny(text, [
      'publish',
      'post a ride',
      'post ride',
      'offer a ride',
      'offer ride',
      'ride publish',
      'ride daalo',
      'ride dalo',
      'publish karo',
      'seat offer',
    ]);
    if (!isPublish) return null;
    return VoiceCommand(
      intent: VoiceIntent.publishRide,
      rawText: raw,
      destination: _extractPlace(text),
      origin: _extractOrigin(text),
      vehicleType: _extractVehicle(text) ?? 'car',
      confidence: 0.88,
    );
  }

  VoiceCommand? _parseInstant(String text, String raw) {
    final isInstant = _hasAny(text, [
      'instant',
      'abhi',
      'right now',
      'book now',
      'jaldi',
      'turant',
      'asap',
      'one tap',
      '1 tap',
    ]);
    final wantsRide = _hasAny(text, [
      'ride',
      'book',
      'jaana',
      'jana',
      'jao',
      'chalo',
      'cab',
      'bike',
      'car',
      'search',
      'dhundo',
      'find',
    ]);
    if (!isInstant || !wantsRide) {
      // "instant" alone → open instant filter
      if (_hasAny(text, ['instant rides', 'instant ride', 'open instant'])) {
        return VoiceCommand(
          intent: VoiceIntent.instantRide,
          rawText: raw,
          destination: _extractPlace(text),
          vehicleType: _extractVehicle(text) ?? 'all',
          confidence: 0.8,
        );
      }
      return null;
    }
    return VoiceCommand(
      intent: VoiceIntent.instantRide,
      rawText: raw,
      destination: _extractPlace(text),
      origin: _extractOrigin(text),
      vehicleType: _extractVehicle(text) ?? 'all',
      confidence: 0.9,
    );
  }

  VoiceCommand? _parseSearch(String text, String raw) {
    final isSearch = _hasAny(text, [
      'search',
      'find',
      'look for',
      'dhundo',
      'dhundho',
      'dikhao',
      'book',
      'ride',
      'jaana',
      'jana',
      'chahiye',
      'chahiye',
      'ke liye',
      'going to',
      'go to',
      'take me',
      'mujhe',
    ]);
    if (!isSearch && _extractPlace(text) == null) return null;
    if (_hasAny(text, ['publish', 'offer a ride', 'post a ride'])) return null;

    return VoiceCommand(
      intent: VoiceIntent.searchRide,
      rawText: raw,
      destination: _extractPlace(text),
      origin: _extractOrigin(text),
      vehicleType: _extractVehicle(text) ?? 'all',
      confidence: 0.82,
    );
  }

  VoiceCommand? _parseExternal(String text, String raw) {
    // "open youtube" / "search coffee on maps" / "google pe search ..."
    final openMatch = RegExp(r'\b(?:open|kholo|launch)\s+([a-z0-9 +]+)').firstMatch(text);
    if (openMatch != null) {
      final app = openMatch.group(1)!.trim();
      if (!_isRideAppWord(app)) {
        return VoiceCommand(
          intent: VoiceIntent.externalAction,
          rawText: raw,
          externalApp: app,
          confidence: 0.75,
        );
      }
    }

    final searchOn = RegExp(
      r'\b(?:search|google|find)\s+(.+?)\s+(?:on|in)\s+([a-z0-9 +]+)',
    ).firstMatch(text);
    if (searchOn != null) {
      return VoiceCommand(
        intent: VoiceIntent.externalAction,
        rawText: raw,
        externalQuery: searchOn.group(1)!.trim(),
        externalApp: searchOn.group(2)!.trim(),
        confidence: 0.8,
      );
    }

    if (_hasAny(text, ['google pe', 'youtube pe', 'maps pe', 'chrome pe'])) {
      final app = text.contains('youtube')
          ? 'youtube'
          : text.contains('maps')
              ? 'maps'
              : text.contains('chrome')
                  ? 'chrome'
                  : 'google';
      final q = text
          .replaceAll(RegExp(r'\b(google|youtube|maps|chrome)\s*pe\b'), '')
          .replaceAll(RegExp(r'\b(search|dhundo|find|kholo|open)\b'), '')
          .trim();
      return VoiceCommand(
        intent: VoiceIntent.externalAction,
        rawText: raw,
        externalApp: app,
        externalQuery: q.isEmpty ? null : q,
        confidence: 0.7,
      );
    }
    return null;
  }

  bool _isRideAppWord(String app) {
    return _hasAny(app, ['ridesaathi', 'ride', 'profile', 'inbox', 'publish']);
  }

  String? _extractVehicle(String text) {
    if (_hasAny(text, ['bike', 'scooter', 'two wheeler', '2 wheeler', 'activa'])) {
      return 'bike';
    }
    if (_hasAny(text, ['car', 'cab', 'sedan', 'suv', 'creta', 'swift'])) {
      return 'car';
    }
    if (_hasAny(text, ['instant'])) return 'instant';
    return null;
  }

  String? _extractOrigin(String text) {
    // "from Delhi to Jaipur" / "delhi se jaipur"
    final fromTo = RegExp(
      r'(?:from|se)\s+([a-z0-9 .]+?)\s+(?:to|tak|ke liye|for)\s+',
    ).firstMatch(text);
    if (fromTo != null) {
      final o = _canonicalizePlace(fromTo.group(1)!);
      if (o != null) return o;
    }
    return null;
  }

  String? _extractPlace(String text) {
    // Prefer explicit "to X" / "ke liye X" / "X jaana"
    final patterns = <RegExp>[
      RegExp(r'(?:to|tak|towards|for)\s+([a-z0-9 .]{2,40})$'),
      RegExp(r'(?:ke liye|keliye)\s+([a-z0-9 .]{2,40})'),
      RegExp(r'^([a-z0-9 .]{2,40})\s+(?:jaana|jana|jao|chalo|jaana hai)'),
      RegExp(r'(?:ride to|book to|go to|going to)\s+([a-z0-9 .]{2,40})'),
      RegExp(r'(?:dhundo|search|find)\s+(?:bike |car |instant )?ride(?:s)?\s+(?:to |for )?([a-z0-9 .]{2,40})'),
    ];
    for (final re in patterns) {
      final m = re.firstMatch(text);
      if (m != null) {
        final place = _canonicalizePlace(m.group(1)!);
        if (place != null) return place;
      }
    }

    // Known city dictionary scan (longest first).
    final sorted = [..._cities]..sort((a, b) => b.length.compareTo(a.length));
    for (final c in sorted) {
      if (text.contains(c)) return _canonicalizePlace(c);
    }
    return null;
  }

  String? _canonicalizePlace(String raw) {
    var p = raw.trim().toLowerCase();
    p = p.replaceAll(RegExp(r'\b(please|abhi|now|ride|rides|bike|car|instant|the|a|an)\b'), '');
    p = p.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (p.isEmpty || p.length < 2) return null;

    const aliases = <String, String>{
      'cp': 'Connaught Place',
      'connaught place': 'Connaught Place',
      'gurgaon': 'Gurugram',
      'gurugram': 'Gurugram',
      'bangalore': 'Bengaluru',
      'bengaluru': 'Bengaluru',
      'new delhi': 'New Delhi',
      'delhi': 'Delhi',
      'noida': 'Noida',
      'saket': 'Saket',
      'jaipur': 'Jaipur',
      'mumbai': 'Mumbai',
      'pune': 'Pune',
      'hyderabad': 'Hyderabad',
      'chennai': 'Chennai',
      'kolkata': 'Kolkata',
      'chandigarh': 'Chandigarh',
      'ahmedabad': 'Ahmedabad',
      'cyber hub': 'Cyber Hub',
      'dwarka': 'Dwarka',
      'airport': 'Airport',
      'igia': 'IGI Airport',
    };
    if (aliases.containsKey(p)) return aliases[p];

    // Title-case unknown landmarks.
    return p.split(' ').where((w) => w.isNotEmpty).map((w) {
      return '${w[0].toUpperCase()}${w.length > 1 ? w.substring(1) : ''}';
    }).join(' ');
  }

  String _norm(String input) {
    var t = input.toLowerCase().trim();
    t = t.replaceAll(RegExp(r'[^\w\s+]'), ' ');
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Common Hinglish transliteration fixes
    t = t
        .replaceAll('jaana', 'jaana')
        .replaceAll('dhundho', 'dhundo')
        .replaceAll('dikhao', 'dikhao');
    return t;
  }

  bool _hasAny(String text, List<String> needles) {
    for (final n in needles) {
      if (text.contains(n)) return true;
    }
    return false;
  }
}
