/// Detects country/state from OCR raw text using anchor keywords
class CountryDetector {
  /// Detect country from raw ML Kit text output
  /// Returns: MY, AU_VIC, AU_WA, IN_TN, or UNKNOWN
  static String detect(String rawText) {
    final t = rawText.toUpperCase();

    // 🇲🇾 Malaysia Detection
    if (t.contains('LESEN MEMANDU') ||
        t.contains('WARGANEGARA') ||
        t.contains('NO. PENGENALAN') ||
        t.contains('NO PENGENALAN')) {
      return 'MY';
    }

    // 🇦🇺 Victoria, Australia Detection
    if (t.contains('VICTORIA AUSTRALIA') || t.contains('VICROADS')) {
      return 'AU_VIC';
    }

    // 🇦🇺 Western Australia Detection
    if (t.contains('WESTERN AUSTRALIA') ||
        (t.contains('DEPARTMENT OF TRANSPORT') && t.contains('GWELUP')) ||
        t.contains('PROVISIONAL TO')) {
      return 'AU_WA';
    }

    // 🇮🇳 Tamil Nadu, India Detection
    if (t.contains('UNION OF INDIA') ||
        t.contains('TAMIL NADU') ||
        t.contains('DL. NO') ||
        t.contains('DL NO') ||
        t.contains('SON/DAUGHTER') ||
        t.contains('SON OF') ||
        t.contains('DAUGHTER OF')) {
      return 'IN_TN';
    }

    return 'UNKNOWN';
  }

  /// Get confidence level for country detection
  static double getDetectionConfidence(String rawText, String detectedCountry) {
    if (detectedCountry == 'UNKNOWN') return 0.0;

    final t = rawText.toUpperCase();
    int matchCount = 0;
    int totalKeywords = 3;

    switch (detectedCountry) {
      case 'MY':
        if (t.contains('LESEN MEMANDU')) matchCount++;
        if (t.contains('WARGANEGARA')) matchCount++;
        if (t.contains('NO. PENGENALAN') || t.contains('NO PENGENALAN'))
          matchCount++;
        break;

      case 'AU_VIC':
        if (t.contains('VICTORIA AUSTRALIA')) matchCount++;
        if (t.contains('VICROADS')) matchCount++;
        if (t.contains('LICENCE EXPIRY')) matchCount++;
        break;

      case 'AU_WA':
        if (t.contains('WESTERN AUSTRALIA')) matchCount++;
        if (t.contains('DEPARTMENT OF TRANSPORT')) matchCount++;
        if (t.contains('GWELUP') || t.contains('PROVISIONAL TO')) matchCount++;
        break;

      case 'IN_TN':
        if (t.contains('UNION OF INDIA')) matchCount++;
        if (t.contains('TAMIL NADU')) matchCount++;
        if (t.contains('DL. NO') || t.contains('DL NO')) matchCount++;
        break;
    }

    return matchCount / totalKeywords;
  }

  /// Validate if detected country is supported
  static bool isSupported(String country) {
    return ['MY', 'AU_VIC', 'AU_WA', 'IN_TN'].contains(country);
  }

  /// Get list of supported countries
  static List<String> get supportedCountries => [
    'MY',
    'AU_VIC',
    'AU_WA',
    'IN_TN',
  ];

  /// Get country display name
  static String getCountryName(String countryCode) {
    switch (countryCode) {
      case 'MY':
        return '🇲🇾 Malaysia';
      case 'AU_VIC':
        return '🇦🇺 Victoria, Australia';
      case 'AU_WA':
        return '🇦🇺 Western Australia';
      case 'IN_TN':
        return '🇮🇳 Tamil Nadu, India';
      default:
        return 'Unknown';
    }
  }
}
