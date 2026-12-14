import 'dart:math';

/// Zero-cost on-device verification helpers (no paid APIs).
class VerificationHelpers {
  VerificationHelpers._();

  static const blockedEmailDomains = {
    'gmail.com',
    'yahoo.com',
    'outlook.com',
    'hotmail.com',
    'rediffmail.com',
    'googlemail.com',
    'ymail.com',
    'live.com',
    'icloud.com',
    'protonmail.com',
  };

  /// Free public inboxes are blocked. Corporate / .edu.in / .ac.in allowed.
  static bool isAllowedWorkOrCollegeEmail(String email) {
    final trimmed = email.trim().toLowerCase();
    final at = trimmed.lastIndexOf('@');
    if (at <= 0 || at == trimmed.length - 1) return false;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) return false;

    final domain = trimmed.substring(at + 1);
    if (blockedEmailDomains.contains(domain)) return false;

    if (domain.endsWith('.edu.in') ||
        domain.endsWith('.ac.in') ||
        domain.endsWith('.edu') ||
        domain.endsWith('.ac.uk')) {
      return true;
    }

    // Corporate: not a known free mailbox, has a real TLD.
    return domain.contains('.') && domain.split('.').last.length >= 2;
  }

  /// Local 6-digit OTP — structured so Firebase Phone Auth can replace this later.
  static String generateOtp({int length = 6}) {
    final rng = Random.secure();
    return List.generate(length, (_) => rng.nextInt(10)).join();
  }

  static String normalizeName(String name) => name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// True if all profile name tokens (len >= 2) appear in OCR / document text.
  static bool profileNameMatchesDocument({
    required String profileName,
    required String documentText,
  }) {
    final tokens = normalizeName(profileName)
        .split(' ')
        .where((t) => t.length >= 2)
        .toList();
    if (tokens.isEmpty) return false;
    final hay = normalizeName(documentText);
    return tokens.every(hay.contains);
  }

  static String digitsOnly(String input) =>
      input.replaceAll(RegExp(r'\D'), '');

  /// Verhoeff checksum used by UIDAI for Aadhaar.
  static bool isValidAadhaar(String raw) {
    final digits = digitsOnly(raw);
    if (digits.length != 12) return false;
    if (!RegExp(r'^[2-9]\d{11}$').hasMatch(digits)) return false;
    return _verhoeffCheck(digits);
  }

  static String maskAadhaar(String raw) {
    final digits = digitsOnly(raw);
    if (digits.length < 4) return 'XXXX XXXX XXXX';
    final last4 = digits.substring(digits.length - 4);
    return 'XXXX XXXX $last4';
  }

  /// Indian DL patterns: e.g. DL-0720110012345 / MH14 20110012345.
  static final dlPattern = RegExp(
    r'\b([A-Z]{2})[-\s]?(\d{2})[-\s]?(\d{4,11})\b',
    caseSensitive: false,
  );

  static bool looksLikeDrivingLicence(String text) {
    final upper = text.toUpperCase();
    final hasKeyword = upper.contains('DRIVING LICEN') ||
        upper.contains('DRIVING LICENSE') ||
        upper.contains('TRANSPORT') ||
        upper.contains('LICENCE NO') ||
        upper.contains('LICENSE NO');
    return hasKeyword && dlPattern.hasMatch(upper.replaceAll('\n', ' '));
  }

  static String? extractDlNumber(String text) {
    final match = dlPattern.firstMatch(text.toUpperCase().replaceAll('\n', ' '));
    if (match == null) return null;
    return '${match.group(1)}${match.group(2)}${match.group(3)}'.toUpperCase();
  }

  static bool looksLikeAadhaarDocument(String text) {
    // Verhoeff-valid 12-digit UID is the hard gate; keywords add confidence.
    return extractAadhaarMasked(text) != null;
  }

  static String? extractAadhaarMasked(String text) {
    final spaced = RegExp(r'\d{4}\s?\d{4}\s?\d{4}').allMatches(text);
    for (final m in spaced) {
      final raw = m.group(0)!;
      if (isValidAadhaar(raw)) return maskAadhaar(raw);
    }
    final digits = digitsOnly(text);
    for (var i = 0; i <= digits.length - 12; i++) {
      final slice = digits.substring(i, i + 12);
      if (isValidAadhaar(slice)) return maskAadhaar(slice);
    }
    return null;
  }

  /// Indian vehicle registration, e.g. DL01AB1234 / DL 8C AA 2190.
  static final vehicleRegPattern = RegExp(
    r'\b([A-Z]{2})[-\s]?(\d{1,2})[-\s]?([A-Z]{1,3})[-\s]?(\d{1,4})\b',
    caseSensitive: false,
  );

  static bool looksLikeRcDocument(String text) {
    final upper = text.toUpperCase();
    final hasKeyword = upper.contains('REGISTRATION') ||
        upper.contains('CERTIFICATE') ||
        upper.contains('REGN') ||
        upper.contains('MOTOR VEHICLE') ||
        upper.contains('CHASSIS') ||
        upper.contains('ENGINE');
    return hasKeyword &&
        vehicleRegPattern.hasMatch(upper.replaceAll('\n', ' '));
  }

  static String? extractVehicleReg(String text) {
    final match =
        vehicleRegPattern.firstMatch(text.toUpperCase().replaceAll('\n', ' '));
    if (match == null) return null;
    final state = match.group(1)!;
    final rto = match.group(2)!.padLeft(2, '0');
    final series = match.group(3)!;
    final num = match.group(4)!;
    return '$state$rto$series$num'.toUpperCase();
  }

  static String maskPlate(String plate) {
    final clean = plate.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    if (clean.length <= 4) return clean;
    return '${'*' * (clean.length - 4)}${clean.substring(clean.length - 4)}';
  }

  // --- Verhoeff ---
  static const _d = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
    [1, 2, 3, 4, 0, 6, 7, 8, 9, 5],
    [2, 3, 4, 0, 1, 7, 8, 9, 5, 6],
    [3, 4, 0, 1, 2, 8, 9, 5, 6, 7],
    [4, 0, 1, 2, 3, 9, 5, 6, 7, 8],
    [5, 9, 8, 7, 6, 0, 4, 3, 2, 1],
    [6, 5, 9, 8, 7, 1, 0, 4, 3, 2],
    [7, 6, 5, 9, 8, 2, 1, 0, 4, 3],
    [8, 7, 6, 5, 9, 3, 2, 1, 0, 4],
    [9, 8, 7, 6, 5, 4, 3, 2, 1, 0],
  ];

  static const _p = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
    [1, 5, 7, 6, 2, 8, 3, 0, 9, 4],
    [5, 8, 0, 3, 7, 9, 6, 1, 4, 2],
    [8, 9, 1, 6, 0, 4, 3, 5, 2, 7],
    [9, 4, 5, 3, 1, 2, 6, 8, 7, 0],
    [4, 2, 8, 6, 5, 7, 3, 9, 0, 1],
    [2, 7, 9, 3, 8, 0, 6, 4, 1, 5],
    [7, 0, 4, 6, 9, 1, 3, 2, 5, 8],
  ];

  static bool _verhoeffCheck(String num) {
    var c = 0;
    final reversed = num.split('').reversed.toList();
    for (var i = 0; i < reversed.length; i++) {
      c = _d[c][_p[i % 8][int.parse(reversed[i])]];
    }
    return c == 0;
  }
}
