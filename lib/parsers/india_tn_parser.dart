import '../models/parsed_license.dart';
import 'base_parser.dart';

/// 🇮🇳 Tamil Nadu, India Driver's License Parser
class IndiaTNParser extends BaseLicenseParser {
  @override
  ParsedLicense parse(String rawText) {
    // Pre-process: Remove QR noise before normalization
    final preClean = _filterQRNoise(rawText);

    // Normalize text (converts newlines to spaces)
    final normalizedText = normalizeText(preClean);

    // Also keep original with line breaks for certain patterns
    final textWithLines = preClean.replaceAll(RegExp(r'\s+'), ' ');

    // Extract 5 critical fields with enhanced accuracy
    final dlNumber = _extractDLNumber(normalizedText, textWithLines);
    final name = _extractName(normalizedText, textWithLines);
    final dateOfBirth = _extractDateOfBirth(normalizedText, textWithLines);
    final expiryDate = _extractExpiryDate(normalizedText, textWithLines);
    final countryText = _extractCountry(normalizedText, textWithLines);

    // Optional fields (for backward compatibility)
    final fatherName = _extractFatherName(normalizedText);
    final issueDate = _extractIssueDate(normalizedText);
    final bloodGroup = _extractBloodGroup(normalizedText);
    final address = _extractAddress(normalizedText);

    final license = ParsedLicense(
      country: countryText ?? 'INDIA',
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
  String? _extractDLNumber(String text, String altText) {
    // DIRECT APPROACH: If "DL" exists anywhere, find and extract TN number
    // This is the most aggressive and simple approach

    final patterns = [
      // PRIORITY 1: Anywhere "DL" appears with TN nearby (within 150 chars)
      // Also handles concatenated cases like "DL NoTN58Z20210001242"
      RegExp(
        r'(?:DL|D[LI1])[^\n]{0,150}?(TN\s?[A-Z0-9]{2}\s?[A-Z0-9]{11})',
        caseSensitive: false,
      ),
      // PRIORITY 2: Just find TN number directly (most reliable)
      RegExp(r'(TN\s?[A-Z0-9]{2}\s?[A-Z0-9]{11})'),
      RegExp(r'(TN[\s-:.]*[A-Z0-9]{2}[\s-:.]*[A-Z0-9]{11})'),
      // PRIORITY 3: TN with character confusions
      RegExp(r'(T[N|I]\s?[A-Z0-9]{2}\s?[A-Z0-9]{11})', caseSensitive: false),
    ];

    // Try both text versions
    for (final textVersion in [text, altText]) {
      for (final pattern in patterns) {
        final matches = pattern.allMatches(textVersion);
        for (final match in matches) {
          String? cleaned;

          // Extract matched group
          if (match.groupCount >= 1 && match.group(1) != null) {
            cleaned = match.group(1)!;
          } else {
            cleaned = match.group(0)!;
          }

          // Clean and normalize
          cleaned = cleaned
              .replaceAll(RegExp(r'[OoØ]', caseSensitive: false), '0')
              .replaceAll(RegExp(r'[I|l]', caseSensitive: false), '1')
              .replaceAll(
                RegExp(r'[Z]', caseSensitive: false),
                '2',
              ) // Z often confused with 2
              .replaceAll(RegExp(r'[^TN0-9\s]'), '')
              .replaceAll(RegExp(r'\s+'), '')
              .toUpperCase()
              .trim();

          // Validate: should start with TN and have total 15 chars (TN + 13 digits)
          if (cleaned.startsWith('TN') && cleaned.length == 15) {
            final digitsOnly = cleaned.substring(2); // Remove TN
            if (RegExp(r'^\d{13}$').hasMatch(digitsOnly)) {
              // Format as TN## ###########
              return 'TN${digitsOnly.substring(0, 2)} ${digitsOnly.substring(2)}';
            }
          }
        }
      }
    }

    return null;
  }

  /// Extract name
  /// Example: MOHAMED ARIF A
  String? _extractName(String text, String altText) {
    final patterns = [
      // Standard: Name: MOHAMED ARIF A (with label)
      RegExp(
        r'(?:Name|NAME|Nam[e3]|Narne)\s*:?\s*([A-Z][A-Z\s]+?)(?=\s+(?:Son|Daughter|Wife|S/[oO]|D/[oO]|Address|Blood|Date|DL\s*No|License))',
        caseSensitive: false,
      ),
      // After DL number, look for capitalized name (no label needed)
      RegExp(
        r'(?:DL\s*No|License)[^\n]{0,50}TN\d{2}\s?\d{11}[^A-Z]{0,20}([A-Z][A-Z]+(?:\s+[A-Z]+){1,3})(?=\s+(?:Son|Daughter|S/[oO]|D/[oO]|Date|Address))',
        caseSensitive: false,
      ),
      // Between TN number and Son/Daughter (no label)
      RegExp(
        r'TN\d{2}\s?\d{11}[^A-Z]{0,30}([A-Z][A-Z]+(?:\s+[A-Z]+){1,3})(?=\s+(?:Son|Daughter|S/[oO]|D/[oO]))',
        caseSensitive: false,
      ),
      // Look for 2-4 capitalized words before Son/Daughter
      RegExp(
        r'(?<!\d)([A-Z][A-Z]+(?:\s+[A-Z]+){1,3})(?=\s+(?:Son|Daughter|S/[oO]|D/[oO]))',
      ),
      // Fallback: Name followed by 2-4 capitalized words
      RegExp(r'Name\s*:?\s*([A-Z]+(?:\s+[A-Z]+){1,3})\b', caseSensitive: false),
    ];

    // Try both text versions
    for (final textVersion in [text, altText]) {
      for (final pattern in patterns) {
        final matches = pattern.allMatches(textVersion);
        for (final match in matches) {
          String? cleaned;

          if (match.groupCount >= 1 && match.group(1) != null) {
            cleaned = match.group(1)!;
          } else {
            continue;
          }

          cleaned = cleaned
              .replaceAll(RegExp(r'\s+'), ' ')
              .replaceAll(
                RegExp(r'(Son|Daughter|Wife|S/o|D/o).*', caseSensitive: false),
                '',
              )
              .replaceAll(RegExp(r'\d'), '') // Remove any digits
              .toUpperCase()
              .trim();

          // Validate: should have at least 2 chars, 2-4 words, no special chars
          if (cleaned.length >= 2 &&
              cleaned.length <= 50 &&
              !cleaned.contains(RegExp(r'[^A-Z\s]')) &&
              cleaned.split(' ').length >= 2 &&
              cleaned.split(' ').length <= 4) {
            return cleaned;
          }
        }
      }
    }

    return null;
  }

  /// Extract father/guardian name
  /// Example: ABUDHEER J
  String? _extractFatherName(String text) {
    // Pattern for "Son/Daughter/Wife of" - text is normalized
    final patterns = [
      // Full form: Son/Daughter/Wife of
      RegExp(
        r'(?:Son/Daughter/Wife of|Son of|Daughter of)\s+([A-Z][A-Z\s]+?)(?=\s+Address|\s+Blood|\s+Valid|$)',
        caseSensitive: false,
      ),
      // Short form: S/o, D/o
      RegExp(
        r'(?:S/o|D/o)\s+([A-Z][A-Z\s]+?)(?=\s+Address|\s+Blood|\s+Valid|$)',
        caseSensitive: false,
      ),
      // Handle OCR variations like "Son/DaughtecWife of"
      RegExp(
        r'Son/Daugh[a-z]+Wife\s+of\s+([A-Z][A-Z\s]+?)(?=\s+Address|\s+Blood|\s+Valid|$)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = extractFirst(text, pattern);
      if (match != null) {
        return match.replaceAll(RegExp(r'\s+'), ' ').toUpperCase().trim();
      }
    }

    return null;
  }

  /// Extract date of birth in format: DD-MM-YYYY
  /// Example: 05-12-2001
  String? _extractDateOfBirth(String text, String altText) {
    // DIRECT APPROACH: If "Birth" or "DOB" exists, extract date nearby
    final patterns = [
      // PRIORITY 1: DOB or Date of Birth with date nearby
      RegExp(
        r'(?:DOB|D[O0]B|Date\s+of\s+Birth|Date\s+Of\s+Birth|Birth)[^\d]{0,15}(\d{2}[-./]\d{2}[-./]\d{4})',
        caseSensitive: false,
      ),
      // PRIORITY 2: Look for birth year pattern (19xx or 20xx before 2010)
      RegExp(r'(\d{2}[-./]\d{2}[-./](?:19\d{2}|200\d|201\d))'),
    ];

    // Try both text versions
    for (final textVersion in [text, altText]) {
      for (final pattern in patterns) {
        final matches = pattern.allMatches(textVersion);
        for (final match in matches) {
          String? dateStr;

          if (match.groupCount >= 1 && match.group(1) != null) {
            dateStr = match.group(1)!;
          } else {
            continue;
          }

          // Normalize separator to dash
          dateStr = dateStr.replaceAll(RegExp(r'[./]'), '-');

          // Validate date
          if (_isValidDate(dateStr)) {
            final parts = dateStr.split('-');
            final year = int.parse(parts[2]);

            // DOB should be between 1940-2020 (reasonable birth years)
            if (year >= 1940 && year <= 2020) {
              return dateStr;
            }
          }
        }
      }
    }

    return null;
  }

  /// Extract issue date in format: DD-MM-YYYY
  /// Example: 19-11-2020
  String? _extractIssueDate(String text) {
    // Try multiple patterns for issue date
    final patterns = [
      // Standard format
      RegExp(
        r'(?:Date of Issue|Issue Date|DOI|Date Of Issue)\s*:?\s*(\d{2}-\d{2}-\d{4})',
        caseSensitive: false,
      ),
      // Handle OCR typos like "Date of tssue"
      RegExp(
        r'Date\s+of\s+[tT]?[si]ssue\s+(\d{2}-\d{2}-\d{4})',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = extractFirst(text, pattern);
      if (match != null) {
        return match;
      }
    }

    return null;
  }

  /// Extract expiry/validity date in format: DD-MM-YYYY
  /// Example: 04-12-2041
  String? _extractExpiryDate(String text, String altText) {
    // DIRECT APPROACH: If "Valid" or "Expiry" exists, find and extract date
    // EXCLUDE any dates near "Issue"

    final patterns = [
      // PRIORITY 1: Valid or Expiry with date (most reliable)
      RegExp(
        r'(?:Valid|Expiry|DOE)[^\d]{0,20}(\d{2}[-./]\d{2}[-./]\d{4})',
        caseSensitive: false,
      ),
      // PRIORITY 2: Look for future dates (year >= 2025), not near Issue/Birth
      RegExp(
        r'(?<!Issue[^\d]{0,20})(?<!Birth[^\d]{0,20})(\d{2}[-./]\d{2}[-./](?:202[5-9]|20[3-9]\d|2[1-9]\d{2}))',
      ),
    ];

    // Try both text versions
    for (final textVersion in [text, altText]) {
      for (final pattern in patterns) {
        final matches = pattern.allMatches(textVersion);
        for (final match in matches) {
          String? dateStr;

          if (match.groupCount >= 1 && match.group(1) != null) {
            dateStr = match.group(1)!;
          } else {
            continue;
          }

          // Normalize separator to dash
          dateStr = dateStr.replaceAll(RegExp(r'[./]'), '-');

          // Double-check: ensure this date is NOT near "Issue" keyword
          final issueCheck = RegExp(
            r'Issue[^\d]{0,30}${RegExp.escape(dateStr)}',
            caseSensitive: false,
          );
          if (issueCheck.hasMatch(textVersion)) {
            continue; // Skip if near "Issue"
          }

          // Validate date
          if (_isValidDate(dateStr)) {
            final parts = dateStr.split('-');
            final year = int.parse(parts[2]);

            // Accept if year >= 2020 (expiry dates should be current or future)
            if (year >= 2020) {
              return dateStr;
            }
          }
        }
      }
    }

    return null;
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

  /// Extract country text from the license
  /// Example: UNION OF INDIA, INDIA
  String? _extractCountry(String text, String altText) {
    final patterns = [
      // Full form: UNION OF INDIA
      RegExp(r'(UNION\s+OF\s+INDIA)', caseSensitive: false),
      // With OCR variations
      RegExp(r'(UNI[O0]N\s+[O0]F\s+INDIA)', caseSensitive: false),
      // Just INDIA (word boundary)
      RegExp(r'\b(INDIA)\b', caseSensitive: false),
      // Republic of India
      RegExp(r'(REPUBLIC\s+OF\s+INDIA)', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = extractFirst(text, pattern);
      if (match != null) {
        return match.toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
      }
    }

    return null;
  }

  /// Validate date format DD-MM-YYYY
  bool _isValidDate(String date) {
    final parts = date.split('-');
    if (parts.length != 3) return false;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);

    if (day == null || month == null || year == null) return false;
    if (day < 1 || day > 31) return false;
    if (month < 1 || month > 12) return false;
    if (year < 1900 || year > 2100) return false;

    return true;
  }

  /// Check if date is in the future (for expiry validation)
  bool _isFutureDate(String date) {
    try {
      final parts = date.split('-');
      final year = int.parse(parts[2]);
      final month = int.parse(parts[1]);
      final day = int.parse(parts[0]);

      final dateObj = DateTime(year, month, day);
      final now = DateTime.now();

      return dateObj.isAfter(
        now.subtract(const Duration(days: 365)),
      ); // Allow some past dates
    } catch (e) {
      return false;
    }
  }
}
