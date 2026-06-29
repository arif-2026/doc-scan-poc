/// Parsed driver's license data model for multi-country OCR
class ParsedLicense {
  final String country;
  final String? state;
  final String? fullName;
  final String? licenseNumber;
  final String? dateOfBirth;
  final String? expiryDate;
  final String? issueDate;
  final String? address;
  final String? licenseClass;
  final String? nationality;
  final String? bloodGroup;
  final String? dlNumber; // India-specific
  final String? identityNumber; // Malaysia IC number
  final String? fatherName; // India: Son/Daughter of
  final String? licenseType; // VIC: CAR, etc.
  final String? provisionalTo; // WA: Provisional date
  final double confidence; // 0.0 – 1.0

  ParsedLicense({
    required this.country,
    this.state,
    this.fullName,
    this.licenseNumber,
    this.dateOfBirth,
    this.expiryDate,
    this.issueDate,
    this.address,
    this.licenseClass,
    this.nationality,
    this.bloodGroup,
    this.dlNumber,
    this.identityNumber,
    this.fatherName,
    this.licenseType,
    this.provisionalTo,
    this.confidence = 0.0,
  });

  /// Check if the license is expired
  bool get isExpired {
    if (expiryDate == null) return false;
    try {
      // Try multiple date formats
      final formats = ['dd-MM-yyyy', 'dd/MM/yyyy', 'd MMM yyyy', 'dd MMM yyyy'];

      for (final format in formats) {
        try {
          final expiry = _parseDate(expiryDate!, format);
          return expiry.isBefore(DateTime.now());
        } catch (e) {
          continue;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  DateTime _parseDate(String date, String format) {
    // Simplified date parsing - in production use intl package
    if (format == 'dd-MM-yyyy' || format == 'dd/MM/yyyy') {
      final parts = date.split(RegExp(r'[-/]'));
      if (parts.length == 3) {
        return DateTime(
          int.parse(parts[2]),
          int.parse(parts[1]),
          int.parse(parts[0]),
        );
      }
    }
    throw FormatException('Invalid date format');
  }

  /// Get country display name
  String get countryName {
    // Handle actual country text (e.g., "UNION OF INDIA", "INDIA")
    final upperCountry = country.toUpperCase();
    if (upperCountry.contains('INDIA')) {
      return '🇮🇳 India';
    }

    // Handle country codes
    switch (country) {
      case 'MY':
        return '🇲🇾 Malaysia';
      case 'AU_VIC':
        return '🇦🇺 Victoria, Australia';
      case 'AU_WA':
        return '🇦🇺 Western Australia';
      case 'IN_TN':
        return '🇮🇳 Tamil Nadu, India';
      default:
        return country;
    }
  }

  /// Get confidence interpretation
  String get confidenceLevel {
    if (confidence >= 0.85) return 'High';
    if (confidence >= 0.60) return 'Medium';
    return 'Low';
  }

  /// Get confidence color indicator
  String get confidenceColor {
    if (confidence >= 0.85) return 'green';
    if (confidence >= 0.60) return 'orange';
    return 'red';
  }

  Map<String, dynamic> toJson() {
    return {
      'country': country,
      'state': state,
      'fullName': fullName,
      'licenseNumber': licenseNumber,
      'dateOfBirth': dateOfBirth,
      'expiryDate': expiryDate,
      'issueDate': issueDate,
      'address': address,
      'licenseClass': licenseClass,
      'nationality': nationality,
      'bloodGroup': bloodGroup,
      'dlNumber': dlNumber,
      'identityNumber': identityNumber,
      'fatherName': fatherName,
      'licenseType': licenseType,
      'provisionalTo': provisionalTo,
      'confidence': confidence,
      'isExpired': isExpired,
      'confidenceLevel': confidenceLevel,
    };
  }

  @override
  String toString() {
    return 'ParsedLicense(country: $country, name: $fullName, license: $licenseNumber, confidence: ${(confidence * 100).toStringAsFixed(1)}%)';
  }
}
