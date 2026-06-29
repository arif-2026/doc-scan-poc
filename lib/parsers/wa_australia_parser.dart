import '../models/parsed_license.dart';
import 'base_parser.dart';

/// 🇦🇺 Western Australia Driver's License Parser
class WesternAustraliaParser extends BaseLicenseParser {
  @override
  ParsedLicense parse(String rawText) {
    final text = normalizeText(rawText);

    final name = _extractName(text);
    final licenseNumber = _extractLicenseNumber(text);
    final address = _extractAddress(text);
    final expiryDate = _extractExpiryDate(text);
    final dateOfBirth = _extractDateOfBirth(text);
    final licenseClass = _extractClass(text);
    final provisionalTo = _extractProvisionalTo(text);

    final license = ParsedLicense(
      country: 'AU_WA',
      state: 'Western Australia',
      fullName: name,
      licenseNumber: licenseNumber,
      address: address,
      expiryDate: expiryDate,
      dateOfBirth: dateOfBirth,
      licenseClass: licenseClass,
      provisionalTo: provisionalTo,
    );

    final confidence = calculateConfidence(license);

    return ParsedLicense(
      country: license.country,
      state: license.state,
      fullName: license.fullName,
      licenseNumber: license.licenseNumber,
      address: license.address,
      expiryDate: license.expiryDate,
      dateOfBirth: license.dateOfBirth,
      licenseClass: license.licenseClass,
      provisionalTo: license.provisionalTo,
      confidence: confidence,
    );
  }

  /// Extract name in format: SURNAME, FIRSTNAME MIDDLENAME
  /// Example: STONE, JACOB THOMAS
  String? _extractName(String text) {
    // Pattern for surname, firstname format
    final pattern = RegExp(r'^([A-Z]+,\s+[A-Z\s]+)', multiLine: true);

    final match = extractFirst(text, pattern);
    if (match != null) {
      return match.toUpperCase().trim();
    }

    // Alternative: look for NAME label
    final labelPattern = RegExp(
      r'(?:NAME|LICENCE HOLDER)\s*[:\n]?\s*([A-Z]+,\s+[A-Z\s]+)',
      caseSensitive: false,
      multiLine: true,
    );

    return extractFirst(text, labelPattern)?.toUpperCase().trim();
  }

  /// Extract 7-digit license number
  /// Example: 7920006
  String? _extractLicenseNumber(String text) {
    // Pattern near "LICENCE NUMBER" or "LICENSE NUMBER"
    final pattern = RegExp(
      r'(?:LICENCE NUMBER|LICENSE NUMBER)\s*[:\n]?\s*(\d{7})',
      caseSensitive: false,
    );

    final match = extractFirst(text, pattern);
    if (match != null && match.length == 7) return match;

    // Fallback: look for any 7-digit number (but not postcode)
    final digitPattern = RegExp(r'\b(\d{7})\b');
    final digitMatch = extractFirst(text, digitPattern);
    if (digitMatch != null && digitMatch.length == 7) return digitMatch;

    return null;
  }

  /// Extract address with WA postcode
  /// Example: 6 THE RISE\nGWELUP WA 6018
  String? _extractAddress(String text) {
    // Pattern for address ending with WA + 4-digit postcode
    final pattern = RegExp(
      r'(\d+\s+[A-Z\s]+\n[A-Z]+\s+WA\s+\d{4})',
      caseSensitive: false,
      multiLine: true,
    );

    final match = extractFirst(text, pattern);
    if (match != null) {
      return match.replaceAll('\n', ', ').toUpperCase().trim();
    }

    // Alternative pattern: single line address
    final singleLinePattern = RegExp(
      r'(\d+\s+[A-Z\s]+[A-Z]+\s+WA\s+\d{4})',
      caseSensitive: false,
    );

    final singleMatch = extractFirst(text, singleLinePattern);
    if (singleMatch != null) {
      return singleMatch.toUpperCase().trim();
    }

    // Look for ADDRESS label
    final labelPattern = RegExp(
      r'(?:ADDRESS|ADDR)\s*[:\n]?\s*(.+?WA\s+\d{4})',
      caseSensitive: false,
      multiLine: true,
      dotAll: true,
    );

    final labelMatch = extractFirst(text, labelPattern);
    if (labelMatch != null) {
      return labelMatch.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
    }

    return null;
  }

  /// Extract expiry date in format: DD Mon YYYY
  /// Example: 27 Feb 2022
  String? _extractExpiryDate(String text) {
    final pattern = RegExp(
      r'(?:EXPIRY DATE|EXPIRY)\s*[:\n]?\s*(\d{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract date of birth in format: DD Mon YYYY
  /// Example: 18 Feb 2003
  String? _extractDateOfBirth(String text) {
    final pattern = RegExp(
      r'(?:DATE OF BIRTH|DOB)\s*[:\n]?\s*(\d{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract license class
  /// Example: C-A
  String? _extractClass(String text) {
    final pattern = RegExp(
      r'(?:CLASS|LICENCE CLASS)\s*[:\n]?\s*([A-Z\-]+)',
      caseSensitive: false,
    );

    return extractFirst(text, pattern)?.toUpperCase();
  }

  /// Extract provisional date (for provisional licenses)
  /// Example: 26 Feb 2022
  String? _extractProvisionalTo(String text) {
    final pattern = RegExp(
      r'(?:PROVISIONAL TO)\s*[:\n]?\s*(\d{1,2}\s+(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\s+\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }
}
