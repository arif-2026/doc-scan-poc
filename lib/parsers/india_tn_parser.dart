import '../models/parsed_license.dart';
import 'base_parser.dart';

/// 🇮🇳 Tamil Nadu, India Driver's License Parser
class IndiaTNParser extends BaseLicenseParser {
  @override
  ParsedLicense parse(String rawText) {
    final text = normalizeText(rawText);
    // Filter out QR code noise (>80% non-ASCII)
    final cleanText = _filterQRNoise(text);

    final dlNumber = _extractDLNumber(cleanText);
    final name = _extractName(cleanText);
    final fatherName = _extractFatherName(cleanText);
    final dateOfBirth = _extractDateOfBirth(cleanText);
    final issueDate = _extractIssueDate(cleanText);
    final expiryDate = _extractExpiryDate(cleanText);
    final bloodGroup = _extractBloodGroup(cleanText);
    final address = _extractAddress(cleanText);

    final license = ParsedLicense(
      country: 'IN_TN',
      state: 'Tamil Nadu',
      fullName: name,
      dlNumber: dlNumber,
      licenseNumber: dlNumber,
      fatherName: fatherName,
      dateOfBirth: dateOfBirth,
      issueDate: issueDate,
      expiryDate: expiryDate,
      bloodGroup: bloodGroup,
      address: address,
    );

    final confidence = calculateConfidence(license);

    return ParsedLicense(
      country: license.country,
      state: license.state,
      fullName: license.fullName,
      dlNumber: license.dlNumber,
      licenseNumber: license.licenseNumber,
      fatherName: license.fatherName,
      dateOfBirth: license.dateOfBirth,
      issueDate: license.issueDate,
      expiryDate: license.expiryDate,
      bloodGroup: license.bloodGroup,
      address: license.address,
      confidence: confidence,
    );
  }

  /// Filter out QR code noise (blocks with >80% non-ASCII characters)
  String _filterQRNoise(String text) {
    final lines = text.split('\n');
    final cleaned = <String>[];

    for (final line in lines) {
      final nonAscii = line.runes.where((r) => r > 127).length;
      final ratio = line.isNotEmpty ? nonAscii / line.length : 0;

      // Keep line if less than 80% non-ASCII
      if (ratio < 0.8) {
        cleaned.add(line);
      }
    }

    return cleaned.join('\n');
  }

  /// Extract DL number in format: TN## ##########
  /// Example: TN59 20200006014
  String? _extractDLNumber(String text) {
    // Pattern for Tamil Nadu DL number
    final pattern = RegExp(
      r'(?:DL\.?\s*No\.?|DL\s*Number|DL NO)\s*[:\n]?\s*(TN\d{2}\s?\d{11})',
      caseSensitive: false,
    );

    final match = extractFirst(text, pattern);
    if (match != null) {
      return match.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
    }

    // Fallback: look for TN## pattern followed by digits
    final fallbackPattern = RegExp(r'\b(TN\d{2}\s?\d{11})\b');
    final fallbackMatch = extractFirst(text, fallbackPattern);
    if (fallbackMatch != null) {
      return fallbackMatch.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
    }

    return null;
  }

  /// Extract name
  /// Example: MOHAMED ARIF A
  String? _extractName(String text) {
    final pattern = RegExp(
      r'(?:Name|NAME)\s*[:\n]?\s*([A-Z][A-Z\s]+)',
      multiLine: true,
    );

    final match = extractFirst(text, pattern);
    if (match != null) {
      // Clean up: remove extra spaces and labels
      return match
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceAll(
            RegExp(r'(Son|Daughter|Wife)\s+of.*', caseSensitive: false),
            '',
          )
          .toUpperCase()
          .trim();
    }

    return null;
  }

  /// Extract father/guardian name
  /// Example: ABUDHEER J
  String? _extractFatherName(String text) {
    // Pattern for "Son/Daughter/Wife of"
    final pattern = RegExp(
      r'(?:Son\/Daughter\/Wife of|Son of|Daughter of|S\/o|D\/o)\s*[:\n]?\s*([A-Z][A-Z\s]+)',
      caseSensitive: false,
      multiLine: true,
    );

    final match = extractFirst(text, pattern);
    if (match != null) {
      return match.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
    }

    return null;
  }

  /// Extract date of birth in format: DD-MM-YYYY
  /// Example: 05-12-2001
  String? _extractDateOfBirth(String text) {
    final pattern = RegExp(
      r'(?:Date of Birth|DOB)\s*[:\n]?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract issue date in format: DD-MM-YYYY
  /// Example: 19-11-2020
  String? _extractIssueDate(String text) {
    final pattern = RegExp(
      r'(?:Date of Issue|Issue Date|DOI)\s*[:\n]?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract expiry/validity date in format: DD-MM-YYYY
  /// Example: 04-12-2041
  String? _extractExpiryDate(String text) {
    final pattern = RegExp(
      r'(?:Valid Till|Validity|Valid Upto|Expiry Date)\s*[:\n]?\s*(\d{2}-\d{2}-\d{4})',
      caseSensitive: false,
    );

    return extractFirst(text, pattern);
  }

  /// Extract blood group
  /// Example: B+
  String? _extractBloodGroup(String text) {
    final pattern = RegExp(
      r'(?:Blood Group|Blood Grp|BG)\s*[:\n]?\s*([ABO]{1,2}[\+\-])',
      caseSensitive: false,
    );

    return extractFirst(text, pattern)?.toUpperCase();
  }

  /// Extract address
  String? _extractAddress(String text) {
    // Pattern to capture address block
    final pattern = RegExp(
      r'(?:Address|ADDR)\s*[:\n]?\s*(.+?)(?=\n(?:Pin|PIN|Blood|Date|Valid|DL\.?|$))',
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
