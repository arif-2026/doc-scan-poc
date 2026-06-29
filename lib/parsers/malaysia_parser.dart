import '../models/parsed_license.dart';
import 'base_parser.dart';

/// 🇲🇾 Malaysia Driver's License Parser
class MalaysiaParser extends BaseLicenseParser {
  @override
  ParsedLicense parse(String rawText) {
    // Normalize text to handle common OCR errors
    final text = normalizeText(rawText);

    // Extract fields using Malaysia-specific patterns
    final name = _extractName(text);
    final identityNumber = _extractIdentityNumber(text);
    final validity = _extractValidity(text);
    final licenseClass = _extractClass(text);
    final nationality = _extractNationality(text);
    final address = _extractAddress(text);

    final license = ParsedLicense(
      country: 'MY',
      fullName: name,
      identityNumber: identityNumber,
      dateOfBirth: validity['issueDate'],
      expiryDate: validity['expiryDate'],
      issueDate: validity['issueDate'],
      licenseClass: licenseClass,
      nationality: nationality,
      address: address,
    );

    // Calculate confidence based on matched fields
    final confidence = calculateConfidence(license);

    return ParsedLicense(
      country: license.country,
      fullName: license.fullName,
      identityNumber: license.identityNumber,
      dateOfBirth: license.dateOfBirth,
      expiryDate: license.expiryDate,
      issueDate: license.issueDate,
      licenseClass: license.licenseClass,
      nationality: license.nationality,
      address: license.address,
      confidence: confidence,
    );
  }

  /// Extract name with A/L (son of) or A/P (daughter of) pattern
  /// Example: K GAJENDDRA RAJ A/L KALI DASS
  String? _extractName(String text) {
    // Pattern for names with A/L, A/P, BIN, BINTE
    final pattern = RegExp(
      r'([A-Z][A-Z\s]+(?:A\/L|A\/P|BIN|BINTE|bin|binte)\s+[A-Z\s]+)',
      caseSensitive: false,
    );

    final match = extractFirst(text, pattern);
    if (match != null) return match.toUpperCase().trim();

    // Fallback: extract name near "Nama" or "Name" label
    final namePattern = RegExp(
      r'(?:Nama|Name)\s*[:\n]?\s*([A-Z][A-Z\s\/]+)',
      multiLine: true,
    );
    return extractFirst(text, namePattern)?.toUpperCase().trim();
  }

  /// Extract Malaysian IC number (12 digits, no dashes on card)
  /// Example: 870110105559
  String? _extractIdentityNumber(String text) {
    // Try 12-digit format (YYMMDD-PB-XXXX)
    final pattern12 = RegExp(r'\b(\d{12})\b');
    final match12 = extractFirst(text, pattern12);

    // Validate it looks like an IC (first 6 digits should be valid date)
    if (match12 != null && _isValidMalaysianIC(match12)) {
      return match12;
    }

    // Try format with dashes: 870110-10-5559
    final patternDash = RegExp(r'(\d{6}-\d{2}-\d{4})');
    final matchDash = extractFirst(text, patternDash);
    if (matchDash != null) {
      return matchDash.replaceAll('-', '');
    }

    // Try extracting near "No. Pengenalan" label
    final labelPattern = RegExp(
      r'(?:No\.?\s*Pengenalan|Identity No\.?|IC No\.?)\s*[:\n]?\s*(\d{6}-?\d{2}-?\d{4})',
      caseSensitive: false,
    );
    final matchLabel = extractFirst(text, labelPattern);
    if (matchLabel != null) {
      return matchLabel.replaceAll('-', '');
    }

    return null;
  }

  /// Validate Malaysian IC number (basic check)
  bool _isValidMalaysianIC(String ic) {
    if (ic.length != 12) return false;

    final year = int.tryParse(ic.substring(0, 2));
    final month = int.tryParse(ic.substring(2, 4));
    final day = int.tryParse(ic.substring(4, 6));

    if (year == null || month == null || day == null) return false;
    if (month < 1 || month > 12) return false;
    if (day < 1 || day > 31) return false;

    return true;
  }

  /// Extract validity dates (issue and expiry)
  /// Format: 22/04/2019 - 10/01/2025
  Map<String, String?> _extractValidity(String text) {
    // Pattern for validity range
    final pattern = RegExp(
      r'(\d{2}\/\d{2}\/\d{4})\s*-\s*(\d{2}\/\d{2}\/\d{4})',
    );

    final match = pattern.firstMatch(text);
    if (match != null) {
      return {'issueDate': match.group(1), 'expiryDate': match.group(2)};
    }

    // Try extracting from labeled fields
    final tempohPattern = RegExp(
      r'(?:Tempoh|Validity|Valid)\s*[:\n]?\s*(\d{2}\/\d{2}\/\d{4})\s*-\s*(\d{2}\/\d{2}\/\d{4})',
      caseSensitive: false,
    );

    final tempohMatch = tempohPattern.firstMatch(text);
    if (tempohMatch != null) {
      return {
        'issueDate': tempohMatch.group(1),
        'expiryDate': tempohMatch.group(2),
      };
    }

    return {'issueDate': null, 'expiryDate': null};
  }

  /// Extract license class (e.g., D for private vehicle)
  String? _extractClass(String text) {
    final pattern = RegExp(
      r'(?:Kelas|Class)\s*[:\n]?\s*([A-Z\d]+)',
      caseSensitive: false,
      multiLine: true,
    );

    return extractFirst(text, pattern)?.toUpperCase();
  }

  /// Extract nationality
  /// Example: MALAYSIA
  String? _extractNationality(String text) {
    final pattern = RegExp(
      r'(?:Warganegara|Nationality)\s*[:\n]?\s*([A-Z]+)',
      caseSensitive: false,
      multiLine: true,
    );

    return extractFirst(text, pattern)?.toUpperCase();
  }

  /// Extract address (multiline)
  /// Example: NO 51-D JLN DESA BAKTI...
  String? _extractAddress(String text) {
    // Pattern to capture address block until next uppercase label
    final pattern = RegExp(
      r'(?:Alamat|Address)[:\n\s]+(.+?)(?=\n[A-Z]{2,}|\n\d{6}|$)',
      caseSensitive: false,
      multiLine: true,
      dotAll: true,
    );

    final match = pattern.firstMatch(text);
    if (match != null) {
      final address = match.group(1)?.trim();
      // Clean up: remove excessive newlines, normalize spaces
      return address?.replaceAll(RegExp(r'\s+'), ' ').trim();
    }

    return null;
  }
}
