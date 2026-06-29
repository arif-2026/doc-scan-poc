import '../models/parsed_license.dart';
import 'malaysia_parser.dart';
import 'vic_australia_parser.dart';
import 'wa_australia_parser.dart';
import 'india_tn_parser.dart';

/// Base abstract class for license parsers
abstract class BaseLicenseParser {
  /// Parse raw OCR text into structured ParsedLicense object
  ParsedLicense parse(String rawText);

  /// Calculate confidence score based on matched fields
  double calculateConfidence(ParsedLicense license) {
    int total = 0;
    int matched = 0;

    void check(String? val) {
      total++;
      if (val != null && val.trim().isNotEmpty) matched++;
    }

    check(license.fullName);
    check(license.licenseNumber);
    check(license.dateOfBirth);
    check(license.expiryDate);
    check(license.address);
    check(license.licenseClass);

    return total > 0 ? matched / total : 0.0;
  }

  /// Clean and normalize text for parsing
  String normalizeText(String text) {
    // Remove excessive whitespace
    text = text.replaceAll(RegExp(r'\s+'), ' ');

    // Normalize common OCR errors for Malaysian licenses
    text = text.replaceAll(RegExp(r'A\s*[I1]L'), 'A/L'); // AIL, A1L, A IL → A/L
    text = text.replaceAll(RegExp(r'A\s*[I1]P'), 'A/P'); // AIP, A1P, A IP → A/P

    return text;
  }

  /// Extract first regex match
  String? extractFirst(String text, RegExp pattern) {
    final match = pattern.firstMatch(text);
    return match?.group(1)?.trim();
  }

  /// Extract all regex matches
  List<String> extractAll(String text, RegExp pattern) {
    return pattern
        .allMatches(text)
        .map((m) => m.group(1)?.trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// Merge consecutive uppercase lines (useful for multi-line names)
  String mergeUppercaseLines(String text) {
    final lines = text.split('\n');
    final merged = <String>[];
    String? current;

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      if (RegExp(r'^[A-Z\s/]+$').hasMatch(trimmed)) {
        if (current == null) {
          current = trimmed;
        } else {
          current = '$current $trimmed';
        }
      } else {
        if (current != null) {
          merged.add(current);
          current = null;
        }
        merged.add(trimmed);
      }
    }

    if (current != null) {
      merged.add(current);
    }

    return merged.join('\n');
  }
}

/// Factory class to get appropriate parser for detected country
class ParserFactory {
  static BaseLicenseParser getParser(String country) {
    switch (country) {
      case 'MY':
        return MalaysiaParser();
      case 'AU_VIC':
        return VictoriaParser();
      case 'AU_WA':
        return WesternAustraliaParser();
      case 'IN_TN':
        return IndiaTNParser();
      default:
        throw UnsupportedError('Country not supported: $country');
    }
  }

  /// Check if country is supported
  static bool isSupported(String country) {
    return ['MY', 'AU_VIC', 'AU_WA', 'IN_TN'].contains(country);
  }
}
