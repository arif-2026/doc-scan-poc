/// Example usage of the Multi-Country OCR License Scanner
///
/// This file demonstrates how to use the scanner in your Flutter app

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../controllers/license_scanner_controller.dart';
import '../models/parsed_license.dart';

/// Example 1: Basic Usage with Camera/Gallery
void exampleBasicUsage() {
  // Initialize controller (typically done in GetMaterialApp or route)
  final controller = Get.put(LicenseScannerController());

  // Process an image (called after user picks image)
  // final inputImage = InputImage.fromFilePath(imagePath);
  // await controller.processImage(inputImage);

  // Access results
  // final license = controller.parsedLicense.value;
  // if (license != null) {
  //   print('Country: ${license.countryName}');
  //   print('Name: ${license.fullName}');
  //   print('License #: ${license.licenseNumber}');
  //   print('Confidence: ${(license.confidence * 100).toStringAsFixed(1)}%');
  // }
}

/// Example 2: Manual Country Override
void exampleManualCountryOverride() {
  // final controller = Get.find<LicenseScannerController>();

  // If auto-detection fails, manually retry with specific country
  // await controller.retryWithCountry('MY');  // Malaysia
  // await controller.retryWithCountry('AU_VIC');  // Victoria, Australia
  // await controller.retryWithCountry('AU_WA');  // Western Australia
  // await controller.retryWithCountry('IN_TN');  // Tamil Nadu, India
}

/// Example 3: Custom Widget Using Controller
class CustomLicenseScannerWidget extends StatelessWidget {
  const CustomLicenseScannerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LicenseScannerController>();

    return Obx(() {
      if (controller.isScanning.value) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(controller.processingStage.value),
            ],
          ),
        );
      }

      final license = controller.parsedLicense.value;
      if (license == null) {
        return const Center(child: Text('No license scanned'));
      }

      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Country badge
          _buildInfoCard('Country', license.countryName),

          // Name
          if (license.fullName != null)
            _buildInfoCard('Full Name', license.fullName!),

          // License number
          if (license.licenseNumber != null)
            _buildInfoCard('License Number', license.licenseNumber!),

          // Confidence indicator
          _buildConfidenceCard(license.confidence),
        ],
      );
    });
  }

  Widget _buildInfoCard(String label, String value) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(title: Text(label), subtitle: Text(value)),
    );
  }

  Widget _buildConfidenceCard(double confidence) {
    Color color = confidence >= 0.85
        ? Colors.green
        : confidence >= 0.60
        ? Colors.orange
        : Colors.red;

    return Card(
      color: color.withOpacity(0.1),
      child: ListTile(
        leading: Icon(Icons.analytics, color: color),
        title: const Text('Confidence Score'),
        subtitle: Text('${(confidence * 100).toStringAsFixed(1)}%'),
      ),
    );
  }
}

/// Example 4: Field Validation
class LicenseValidator {
  /// Validate Malaysian IC number format
  static bool validateMalaysianIC(String? ic) {
    if (ic == null) return false;

    // Must be 12 digits
    if (!RegExp(r'^\d{12}$').hasMatch(ic)) return false;

    // Check date portion (YYMMDD)
    final year = int.tryParse(ic.substring(0, 2));
    final month = int.tryParse(ic.substring(2, 4));
    final day = int.tryParse(ic.substring(4, 6));

    if (year == null || month == null || day == null) return false;
    if (month < 1 || month > 12) return false;
    if (day < 1 || day > 31) return false;

    return true;
  }

  /// Validate Victoria license number (9 digits)
  static bool validateVictoriaLicense(String? license) {
    if (license == null) return false;
    return RegExp(r'^\d{9}$').hasMatch(license);
  }

  /// Validate Western Australia license number (7 digits)
  static bool validateWALicense(String? license) {
    if (license == null) return false;
    return RegExp(r'^\d{7}$').hasMatch(license);
  }

  /// Validate India Tamil Nadu DL number
  static bool validateIndiaTNDL(String? dl) {
    if (dl == null) return false;
    // Format: TN## followed by 11 digits
    return RegExp(r'^TN\d{2}\s?\d{11}$').hasMatch(dl);
  }

  /// Validate based on country
  static bool validate(ParsedLicense license) {
    switch (license.country) {
      case 'MY':
        return validateMalaysianIC(license.identityNumber);
      case 'AU_VIC':
        return validateVictoriaLicense(license.licenseNumber);
      case 'AU_WA':
        return validateWALicense(license.licenseNumber);
      case 'IN_TN':
        return validateIndiaTNDL(license.dlNumber);
      default:
        return false;
    }
  }
}

/// Example 5: Export License Data
extension LicenseExport on ParsedLicense {
  /// Export as formatted text
  String toFormattedText() {
    final buffer = StringBuffer();
    buffer.writeln('License Information');
    buffer.writeln('=' * 40);
    buffer.writeln('Country: $countryName');

    if (fullName != null) buffer.writeln('Name: $fullName');
    if (licenseNumber != null) buffer.writeln('License #: $licenseNumber');
    if (identityNumber != null) buffer.writeln('IC #: $identityNumber');
    if (dateOfBirth != null) buffer.writeln('DOB: $dateOfBirth');
    if (expiryDate != null) buffer.writeln('Expiry: $expiryDate');
    if (address != null) buffer.writeln('Address: $address');

    buffer.writeln('\nConfidence: ${(confidence * 100).toStringAsFixed(1)}%');
    return buffer.toString();
  }

  /// Export as CSV row
  String toCsvRow() {
    return [
      country,
      fullName ?? '',
      licenseNumber ?? '',
      dateOfBirth ?? '',
      expiryDate ?? '',
      address?.replaceAll(',', ';') ?? '',
      (confidence * 100).toStringAsFixed(1),
    ].join(',');
  }
}

/// Example 6: Batch Processing
class BatchLicenseProcessor {
  final controller = Get.find<LicenseScannerController>();
  final results = <ParsedLicense>[];

  Future<void> processMultipleImages(List<String> imagePaths) async {
    for (final path in imagePaths) {
      try {
        final inputImage = InputImage.fromFilePath(path);
        await controller.processImage(inputImage);

        if (controller.parsedLicense.value != null) {
          results.add(controller.parsedLicense.value!);
        }
      } catch (e) {
        print('Error processing $path: $e');
      }
    }

    print('Processed ${results.length}/${imagePaths.length} licenses');
  }

  List<ParsedLicense> getHighConfidenceResults() {
    return results.where((l) => l.confidence >= 0.85).toList();
  }
}
