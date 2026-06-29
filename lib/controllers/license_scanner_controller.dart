import 'package:get/get.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/parsed_license.dart';
import '../services/mlkit_service.dart';
import '../utils/country_detector.dart';
import '../parsers/base_parser.dart';

/// GetX Controller for License Scanner
class LicenseScannerController extends GetxController {
  // Observable states
  final isScanning = false.obs;
  final rawText = ''.obs;
  final detectedCountry = ''.obs;
  final parsedLicense = Rxn<ParsedLicense>();
  final confidenceScore = 0.0.obs;
  final errorMessage = ''.obs;
  final processingStage = ''.obs;

  /// Process image and extract license data
  Future<void> processImage(InputImage inputImage) async {
    isScanning.value = true;
    errorMessage.value = '';
    processingStage.value = 'Extracting text...';

    try {
      // Step 1: Extract text using ML Kit
      final text = await MLKitService.extractText(inputImage);
      rawText.value = text;

      if (text.trim().isEmpty) {
        throw Exception(
          'No text found in image. Please try again with better lighting.',
        );
      }

      // Step 2: Detect country/state
      processingStage.value = 'Detecting country...';
      final country = CountryDetector.detect(text);
      detectedCountry.value = country;

      if (country == 'UNKNOWN') {
        throw Exception(
          'Could not detect license country. Supported: Malaysia, Victoria AU, Western AU, Tamil Nadu IN',
        );
      }

      // Step 3: Parse license data
      processingStage.value = 'Parsing license data...';
      final parser = ParserFactory.getParser(country);
      final license = parser.parse(text);

      parsedLicense.value = license;
      confidenceScore.value = license.confidence;

      processingStage.value = 'Complete';

      // Provide feedback based on confidence
      if (license.confidence < 0.60) {
        errorMessage.value =
            'Low confidence scan. Please rescan with better image quality.';
      } else if (license.confidence < 0.85) {
        errorMessage.value =
            'Medium confidence. Please verify the extracted data.';
      }
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
      parsedLicense.value = null;
      confidenceScore.value = 0.0;
    } finally {
      isScanning.value = false;
      processingStage.value = '';
    }
  }

  /// Reset scanner state
  void reset() {
    isScanning.value = false;
    rawText.value = '';
    detectedCountry.value = '';
    parsedLicense.value = null;
    confidenceScore.value = 0.0;
    errorMessage.value = '';
    processingStage.value = '';
  }

  /// Manually set country (fallback when auto-detection fails)
  Future<void> retryWithCountry(String country) async {
    if (!ParserFactory.isSupported(country)) {
      errorMessage.value = 'Country not supported: $country';
      return;
    }

    errorMessage.value = '';
    processingStage.value = 'Parsing with selected country...';

    try {
      final parser = ParserFactory.getParser(country);
      final license = parser.parse(rawText.value);

      parsedLicense.value = license;
      confidenceScore.value = license.confidence;
      detectedCountry.value = country;

      processingStage.value = 'Complete';
    } catch (e) {
      errorMessage.value = e.toString().replaceFirst('Exception: ', '');
    }
  }

  /// Get confidence level text
  String get confidenceLevel {
    if (confidenceScore.value >= 0.85) return 'High';
    if (confidenceScore.value >= 0.60) return 'Medium';
    return 'Low';
  }

  /// Check if result should be shown
  bool get shouldShowResult => parsedLicense.value != null;

  /// Check if should show warning
  bool get shouldShowWarning =>
      confidenceScore.value < 0.85 && confidenceScore.value >= 0.60;

  /// Check if should suggest rescan
  bool get shouldSuggestRescan => confidenceScore.value < 0.60;

  @override
  void onClose() {
    // Clean up resources
    MLKitService.dispose();
    super.onClose();
  }
}
