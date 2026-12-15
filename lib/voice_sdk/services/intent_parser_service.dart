import '../models/voice_command_model.dart';
import 'gemini_intent_service.dart';

/// Fast zero-cost Hinglish + English parser, with optional Gemini upgrade.
class IntentParserService {
  IntentParserService({GeminiIntentService? gemini}) : _gemini = gemini;

  final GeminiIntentService? _gemini;

  /// Local parse first; optionally enrich with Gemini when [useGemini] is true.
  Future<VoiceCommandModel> parse(
    String raw, {
    bool useGemini = false,
  }) async {
    final local = parseLocal(raw);
    if (!useGemini || _gemini == null || !_gemini.isConfigured) {
      return local;
    }
    if (local.intent != VoiceCommandIntent.unknown && local.confidence >= 0.75) {
      return local;
    }
    final remote = await _gemini.parse(raw);
    return remote ?? local;
  }

  VoiceCommandModel parseLocal(String raw) {
    final text = _norm(raw);
    if (text.isEmpty) {
      return VoiceCommandModel(
        intent: VoiceCommandIntent.unknown,
        rawText: raw,
        confidence: 0.1,
      );
    }

    final app = _extractApp(text);

    // OPEN_APP — "open swiggy", "swiggy kholo"
    if (_hasAny(text, ['open ', 'kholo', 'khol do', 'launch ']) &&
        app != null &&
        !_hasAny(text, ['search', 'order', 'book', 'mangwa', 'dhundo'])) {
      return VoiceCommandModel(
        intent: VoiceCommandIntent.openApp,
        targetApp: app,
        query: '',
        rawText: raw,
        confidence: 0.85,
      );
    }

    // ORDER — "order 2 pizza", "swiggy par burger mangwao"
    if (_hasAny(text, [
          'order ',
          'order a ',
          'mangwao',
          'mangwa do',
          'manga do',
          'buy ',
          'purchase ',
        ]) ||
        (app != null &&
            _hasAny(text, ['par ', 'pe ', 'se ']) &&
            _hasAny(text, ['mangwa', 'order', 'book']))) {
      final qty = _extractQuantity(text);
      final query = _extractOrderQuery(text, app);
      return VoiceCommandModel(
        intent: VoiceCommandIntent.order,
        targetApp: app,
        query: query,
        quantity: qty,
        rawText: raw,
        confidence: query.isEmpty ? 0.55 : 0.88,
      );
    }

    // NAVIGATE — "navigate to saket", "book ride to noida", "maps me jaipur"
    if (_hasAny(text, [
      'navigate',
      'directions',
      'take me to',
      'book ride',
      'ride to',
      'jaana hai',
      'le chalo',
      'maps ',
      'google maps',
    ])) {
      final dest = _extractAfter(text, [
            'navigate to',
            'directions to',
            'take me to',
            'book ride to',
            'ride to',
            'to ',
            'jaana hai',
          ]) ??
          _extractPlaceish(text);
      return VoiceCommandModel(
        intent: VoiceCommandIntent.navigate,
        targetApp: app ?? 'maps',
        query: dest ?? '',
        rawText: raw,
        confidence: (dest == null || dest.isEmpty) ? 0.5 : 0.86,
      );
    }

    // SEARCH — "search shoes on amazon", "youtube pe lo-fi", "dhundo …"
    if (_hasAny(text, [
          'search',
          'find ',
          'look up',
          'dhundo',
          'dhoondo',
          'khojo',
          'google ',
        ]) ||
        app != null) {
      final query = _extractSearchQuery(text, app);
      return VoiceCommandModel(
        intent: VoiceCommandIntent.search,
        targetApp: app,
        query: query,
        rawText: raw,
        confidence: query.isEmpty ? 0.5 : 0.84,
      );
    }

    return VoiceCommandModel(
      intent: VoiceCommandIntent.unknown,
      query: text,
      rawText: raw,
      confidence: 0.2,
    );
  }

  static String _norm(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s\u0900-\u097F-]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static bool _hasAny(String text, List<String> needles) =>
      needles.any(text.contains);

  static String? _extractApp(String text) {
    const apps = <String, List<String>>{
      'swiggy': ['swiggy'],
      'zomato': ['zomato'],
      'amazon': ['amazon', 'amazon india'],
      'flipkart': ['flipkart'],
      'youtube': ['youtube', 'yt'],
      'maps': ['google maps', 'maps', 'gmaps'],
      'uber': ['uber'],
      'chrome': ['chrome', 'browser'],
      'ridesaathi': ['ridesaathi', 'ride saathi'],
    };
    for (final entry in apps.entries) {
      for (final alias in entry.value) {
        if (text.contains(alias)) return entry.key;
      }
    }
    return null;
  }

  static String? _extractQuantity(String text) {
    final digit = RegExp(r'\b(\d+)\b').firstMatch(text);
    if (digit != null) return digit.group(1);
    const words = {
      'ek': '1',
      'one': '1',
      'do': '2',
      'two': '2',
      'teen': '3',
      'three': '3',
      'char': '4',
      'four': '4',
    };
    for (final e in words.entries) {
      if (RegExp('\\b${e.key}\\b').hasMatch(text)) return e.value;
    }
    return null;
  }

  static String _extractOrderQuery(String text, String? app) {
    var t = text;
    for (final w in [
      'order',
      'mangwao',
      'mangwa do',
      'manga do',
      'buy',
      'purchase',
      'please',
      'kar do',
      'karo',
    ]) {
      t = t.replaceAll(w, ' ');
    }
    if (app != null) {
      t = t.replaceAll(app, ' ');
      t = t.replaceAll(' par ', ' ').replaceAll(' pe ', ' ');
    }
    t = t.replaceAll(RegExp(r'\b\d+\b'), ' ');
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _extractSearchQuery(String text, String? app) {
    var t = text;
    for (final w in [
      'search for',
      'search',
      'find',
      'look up',
      'dhundo',
      'dhoondo',
      'khojo',
      'google',
      'on amazon',
      'on flipkart',
      'on youtube',
      'on swiggy',
      'on zomato',
    ]) {
      t = t.replaceAll(w, ' ');
    }
    if (app != null) {
      t = t.replaceAll(app, ' ');
      t = t.replaceAll(' par ', ' ').replaceAll(' pe ', ' ');
    }
    return t.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String? _extractAfter(String text, List<String> markers) {
    for (final m in markers) {
      final i = text.indexOf(m);
      if (i >= 0) {
        final rest = text.substring(i + m.length).trim();
        if (rest.isNotEmpty) return rest.split(RegExp(r'\s+ke\s+liye|\s+par\b')).first.trim();
      }
    }
    return null;
  }

  static String? _extractPlaceish(String text) {
    const places = [
      'saket',
      'noida',
      'delhi',
      'gurugram',
      'gurgaon',
      'jaipur',
      'mumbai',
      'connaught place',
      'cp',
      'airport',
    ];
    for (final p in places) {
      if (text.contains(p)) return p;
    }
    return null;
  }
}
