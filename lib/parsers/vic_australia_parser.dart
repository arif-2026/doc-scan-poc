import '../models/parsed_license.dart';
import 'base_parser.dart';

/// 🇦🇺 Victoria, Australia Driver's License Parser
class VictoriaParser extends BaseLicenseParser {
  @override
  ParsedLicense parse(String rawText) {
    final text = normalizeText(rawText);

    final name = _extractName(text);
    final licenseNumber = _extractLicenseNumber(text);
    final address = _extractAddress(text);
    final expiryDate = _extractExpiryDate(text);
    final dateOfBirth = _extractDateOfBirth(text);
    final licenseType = _extractLicenseType(text);

    final license = ParsedLicense(
      country: 'AU_VIC',
      state: 'Victoria',
      fullName: name,
      licenseNumber: licenseNumber,
      address: address,
      expiryDate: expiryDate,
      dateOfBirth: dateOfBirth,
      licenseType: licenseType,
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
      licenseType: license.licenseType,
      confidence: confidence,
    );
  }

  /// Extract name (first 1-2 lines before address)
  /// Example: MARCUS I LESTRANGE
  String? _extractName(String text) {
    // Try to find name near "NAME" label
    final labelPattern = RegExp(
      r'(?:NAME|LICENCE HOLDER)\s*[:\n]?\s*([A-Z][A-Z\s]+)',
      multiLine: true,
    );
    final labelMatch = extractFirst(text, labelPattern);
    if (labelMatch != null) return labelMatch.toUpperCase().trim();

    // Fallback: look for uppercase name pattern before address
    // Names typically appear in first few lines
    final lines = text.split('\n');
    for (int i = 0; i < lines.length && i < 5; i++) {
      final line = lines[i].trim();
      // Check if line is all uppercase letters (likely name)
      if (RegExp(r'^[A-Z][A-Z\s]{5,}$').hasMatch(line) &&
          !line.contains('VICTORIA') &&
          !line.contains('AUSTRALIA') &&
          !line.contains('LICENCE')) {
        return line;
      }
    }

    return null;
  }

  /// Extract 9-digit license number
  /// Example: 043851140
  String? _extractLicenseNumber(String text) {
    // Pattern near "LICENCE NO" or "LICENSE NO"
    final pattern = RegExp(
      r'(?:LICENCE NO\.?|LICENSE NO\.?)\s*[:\n]?\s*(\d{9})',
      caseSensitive: false,
    );

    final match = extractFirst(text, pattern);
    if (match != null && match.length == 9) return match;

    // Fallback: look for any 9-digit number
    final digitPattern = RegExp(r'\b(\d{9})\b');
    final digitMatch = extractFirst(text, digitPattern);
    if (digitMatch != null && digitMatch.length == 9) return digitMatch;

    return null;
  }

  /// Extract address with VIC postcode
  /// Example: 60 SCENIC CRES ELTHAM VIC 3095
  String? _extractAddress(String text) {
    // Pattern for address ending with VIC + 4-digit postcode
    final pattern = RegExp(
      r'(\d+\s+[A-Z\s]+(?:CRES|ST|RD|AVE|DR|WAY|LANE|COURT|PL|BOULEVARD|TERRACE|STREET|ROAD|AVENUE|DRIVE|PLACE)[\s\S]+?VIC\s+\d{4})',
      caseSensitive: false,
      multiLine: true,
    );

    final match = extractFirst(text, pattern);
    if (match != null) {
      return match.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
    }

    // Alternative: look for ADDRESS label
    final labelPattern = RegExp(
      r'(?:ADDRESS|ADDR)\s*[:\n]?\s*(.+?VIC\s+\d{4})',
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

  /// Extract expiry date (DD-MM-YYYY format)
  /// Example: 27-04-2034
  String? _extractExpiryDate(String text) {
    final pattern = RegExp(
      r'(?:LICENCE EXPIRY|EXPIRY DATE|EXPIRY)\s*[:\n]?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract date of birth (DD-MM-YYYY format)
  /// Example: 06-10-1969
  String? _extractDateOfBirth(String text) {
    final pattern = RegExp(
      r'(?:DATE OF BIRTH|DOB)\s*[:\n]?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract license type
  /// Example: CAR
  String? _extractLicenseType(String text) {
    final pattern = RegExp(
      r'(?:LICENCE TYPE|LICENSE TYPE|TYPE)\s*[:\n]?\s*([A-Z]+)',
      caseSensitive: false,
    );

    return extractFirst(text, pattern)?.toUpperCase();
  }
}
