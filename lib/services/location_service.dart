import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.primary,
    required this.subtitle,
    required this.display,
  });

  final String primary;
  final String subtitle;
  final String display;
}

/// Zero-cost location helpers: GPS + geocoding + OSM Nominatim + local hubs.
class LocationService {
  LocationService._();

  static const userAgent = 'RideSaathiApp/1.0';

  static const localHubs = <PlaceSuggestion>[
    PlaceSuggestion(
      primary: 'Delhi',
      subtitle: 'National Capital Territory',
      display: 'Delhi',
    ),
    PlaceSuggestion(
      primary: 'New Delhi',
      subtitle: 'Delhi',
      display: 'New Delhi',
    ),
    PlaceSuggestion(
      primary: 'Noida',
      subtitle: 'Uttar Pradesh',
      display: 'Noida',
    ),
    PlaceSuggestion(
      primary: 'Gurugram',
      subtitle: 'Haryana',
      display: 'Gurugram',
    ),
    PlaceSuggestion(
      primary: 'Dwarka Sector 21',
      subtitle: 'New Delhi · Metro hub',
      display: 'Dwarka Sector 21, New Delhi',
    ),
    PlaceSuggestion(
      primary: 'Dwarka Sector 10',
      subtitle: 'New Delhi',
      display: 'Dwarka Sector 10, New Delhi',
    ),
    PlaceSuggestion(
      primary: 'Infosys Noida',
      subtitle: 'IT Park · Noida',
      display: 'Infosys Noida',
    ),
    PlaceSuggestion(
      primary: 'Cyber Hub',
      subtitle: 'Gurugram',
      display: 'Cyber Hub, Gurugram',
    ),
    PlaceSuggestion(
      primary: 'Kolkata',
      subtitle: 'West Bengal',
      display: 'Kolkata',
    ),
    PlaceSuggestion(
      primary: 'Salt Lake Sector V',
      subtitle: 'Kolkata · IT hub',
      display: 'Salt Lake Sector V, Kolkata',
    ),
    PlaceSuggestion(
      primary: 'Salt Lake',
      subtitle: 'Kolkata',
      display: 'Salt Lake, Kolkata',
    ),
    PlaceSuggestion(
      primary: 'Jaipur',
      subtitle: 'Rajasthan',
      display: 'Jaipur',
    ),
    PlaceSuggestion(
      primary: 'Bengaluru',
      subtitle: 'Karnataka',
      display: 'Bengaluru',
    ),
    PlaceSuggestion(
      primary: 'Mumbai',
      subtitle: 'Maharashtra',
      display: 'Mumbai',
    ),
    PlaceSuggestion(
      primary: 'Pune',
      subtitle: 'Maharashtra',
      display: 'Pune',
    ),
    PlaceSuggestion(
      primary: 'Hyderabad',
      subtitle: 'Telangana',
      display: 'Hyderabad',
    ),
    PlaceSuggestion(
      primary: 'Chennai',
      subtitle: 'Tamil Nadu',
      display: 'Chennai',
    ),
    PlaceSuggestion(
      primary: 'Ahmedabad',
      subtitle: 'Gujarat',
      display: 'Ahmedabad',
    ),
    PlaceSuggestion(
      primary: 'Chandigarh',
      subtitle: 'Punjab / Haryana',
      display: 'Chandigarh',
    ),
    PlaceSuggestion(
      primary: 'Rajiv Chowk',
      subtitle: 'Delhi Metro · Connaught Place',
      display: 'Rajiv Chowk, New Delhi',
    ),
    PlaceSuggestion(
      primary: 'Kashmere Gate ISBT',
      subtitle: 'Delhi',
      display: 'Kashmere Gate ISBT, Delhi',
    ),
    PlaceSuggestion(
      primary: 'Whitefield',
      subtitle: 'Bengaluru · IT corridor',
      display: 'Whitefield, Bengaluru',
    ),
    PlaceSuggestion(
      primary: 'Hitech City',
      subtitle: 'Hyderabad',
      display: 'Hitech City, Hyderabad',
    ),
    PlaceSuggestion(
      primary: 'Andheri East',
      subtitle: 'Mumbai',
      display: 'Andheri East, Mumbai',
    ),
  ];

  static List<PlaceSuggestion> localMatches(String query, {int limit = 6}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return localHubs.take(limit).toList();
    final hits = localHubs
        .where(
          (h) =>
              h.primary.toLowerCase().contains(q) ||
              h.subtitle.toLowerCase().contains(q) ||
              h.display.toLowerCase().contains(q),
        )
        .toList();
    return hits.take(limit).toList();
  }

  /// Debounced search: instant local hubs + Nominatim (India).
  static Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    final q = query.trim();
    final local = localMatches(q, limit: 6);
    if (q.length < 2) return local;

    try {
      final uri = Uri.https(
        'nominatim.openstreetmap.org',
        '/search',
        {
          'q': q,
          'countrycodes': 'in',
          'format': 'json',
          'addressdetails': '1',
          'limit': '6',
        },
      );
      final res = await http
          .get(
            uri,
            headers: {
              'User-Agent': userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return local;

      final list = jsonDecode(res.body);
      if (list is! List) return local;

      final remote = <PlaceSuggestion>[];
      for (final item in list) {
        if (item is! Map) continue;
        final parsed = _fromNominatim(Map<String, dynamic>.from(item));
        if (parsed != null) remote.add(parsed);
      }

      return _mergeUnique(local, remote, limit: 6);
    } catch (_) {
      return local;
    }
  }

  static Future<String> detectCurrentLocationLabel() async {
    final serviceOn = await Geolocator.isLocationServiceEnabled();
    if (!serviceOn) {
      throw StateError('Location services are turned off. Enable GPS and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permanently denied. Enable it in system settings.',
      );
    }

    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );

    try {
      final marks = await Geocoding().placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      if (marks.isNotEmpty) {
        final label = _formatPlacemark(marks.first);
        if (label.isNotEmpty) return label;
      }
    } catch (_) {
      // Fall through to Nominatim reverse.
    }

    return _reverseNominatim(pos.latitude, pos.longitude);
  }

  static Future<String> _reverseNominatim(double lat, double lon) async {
    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/reverse',
      {
        'lat': '$lat',
        'lon': '$lon',
        'format': 'json',
        'addressdetails': '1',
      },
    );
    final res = await http
        .get(
          uri,
          headers: {
            'User-Agent': userAgent,
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw StateError('Could not resolve your area name.');
    }
    final map = jsonDecode(res.body);
    if (map is! Map) {
      throw StateError('Could not resolve your area name.');
    }
    final suggestion = _fromNominatim(Map<String, dynamic>.from(map));
    if (suggestion == null || suggestion.display.isEmpty) {
      throw StateError('Could not resolve your area name.');
    }
    return suggestion.display;
  }

  static String _formatPlacemark(Placemark p) {
    final locality = [
      p.subLocality,
      p.locality,
      p.subAdministrativeArea,
    ].where((e) => (e ?? '').trim().isNotEmpty).map((e) => e!.trim()).toList();
    final city = (p.locality ?? p.subAdministrativeArea ?? p.administrativeArea ?? '')
        .trim();
    if (locality.isEmpty && city.isEmpty) return '';
    if (locality.isEmpty) return city;
    final head = locality.take(2).join(', ');
    if (city.isNotEmpty && !head.toLowerCase().contains(city.toLowerCase())) {
      return '$head, $city';
    }
    return head;
  }

  static PlaceSuggestion? _fromNominatim(Map<String, dynamic> json) {
    final address = json['address'];
    final addr = address is Map
        ? Map<String, dynamic>.from(address)
        : <String, dynamic>{};

    final primary = (addr['suburb'] ??
            addr['neighbourhood'] ??
            addr['city_district'] ??
            addr['town'] ??
            addr['city'] ??
            addr['village'] ??
            addr['county'] ??
            json['name'] ??
            '')
        .toString()
        .trim();
    if (primary.isEmpty) return null;

    final state = (addr['state'] ?? '').toString().trim();
    final city = (addr['city'] ?? addr['town'] ?? addr['state_district'] ?? '')
        .toString()
        .trim();
    final subtitleParts = <String>[
      if (city.isNotEmpty && city.toLowerCase() != primary.toLowerCase()) city,
      if (state.isNotEmpty) state,
    ];
    final subtitle = subtitleParts.join(' · ');
    final display = subtitle.isEmpty
        ? primary
        : (city.isNotEmpty && !primary.toLowerCase().contains(city.toLowerCase())
            ? '$primary, $city'
            : (state.isNotEmpty && !primary.toLowerCase().contains(state.toLowerCase())
                ? '$primary, $state'
                : primary));

    return PlaceSuggestion(
      primary: primary,
      subtitle: subtitle.isEmpty ? 'India' : subtitle,
      display: display,
    );
  }

  static List<PlaceSuggestion> _mergeUnique(
    List<PlaceSuggestion> a,
    List<PlaceSuggestion> b, {
    required int limit,
  }) {
    final seen = <String>{};
    final out = <PlaceSuggestion>[];
    for (final item in [...a, ...b]) {
      final key = item.display.toLowerCase();
      if (seen.contains(key)) continue;
      seen.add(key);
      out.add(item);
      if (out.length >= limit) break;
    }
    return out;
  }
}
