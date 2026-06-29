import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Service for ML Kit Text Recognition
class MLKitService {
  static final _textRecognizer = TextRecognizer();

  /// Extract text from InputImage using Google ML Kit
  /// Enhanced for better accuracy with old/worn cards
  static Future<String> extractText(InputImage inputImage) async {
    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      // Build structured text with better spacing and line breaks
      final buffer = StringBuffer();

      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          // Clean up common OCR errors
          String cleanedText = line.text;

          // Fix common character misrecognitions
          cleanedText = _fixCommonOCRErrors(cleanedText);

          buffer.writeln(cleanedText);
        }
      }

      return buffer.toString();
    } catch (e) {
      throw Exception('Failed to extract text from image: $e');
    }
  }

  /// Fix common OCR character misrecognitions
  static String _fixCommonOCRErrors(String text) {
    String fixed = text;

    // === FIX "DL No" VARIATIONS (Critical for license number extraction) ===
    // fOL, f0L, fDL, IOL, 1OL, aDL, etc → DL No
    fixed = fixed.replaceAll(
      RegExp(r'[flFIia][O0oDd][ILl1]\s*N[o0]', caseSensitive: false),
      'DL No',
    );
    // D0L, DOL, D1L, DIL, D|L → DL No
    fixed = fixed.replaceAll(
      RegExp(r'D[O0oI1il|]\s*N[o0]', caseSensitive: false),
      'DL No',
    );
    // IDL, 1DL, |DL → DL No
    fixed = fixed.replaceAll(
      RegExp(r'[I1il|]D[LI1il]\s*N[o0]', caseSensitive: false),
      'DL No',
    );
    // Any 1-3 char prefix + DL variations → DL No
    fixed = fixed.replaceAll(
      RegExp(r'[a-z]{0,3}D[LI1il|]\s*N[o0]\.?\s*[:.]*', caseSensitive: false),
      'DL No',
    );
    // License/Licence Number → DL No
    fixed = fixed.replaceAll(
      RegExp(r'Licen[cs]e\s*N[o0]', caseSensitive: false),
      'DL No',
    );

    // === FIX "Name" VARIATIONS (Critical for name extraction) ===
    // Nam3, Narne, Namo → Name
    fixed = fixed.replaceAll(
      RegExp(r'Nam[e3o]\b', caseSensitive: false),
      'Name',
    );
    // Narne, Narrie, Naine → Name
    fixed = fixed.replaceAll(
      RegExp(r'N[ao]r[nmr]e\b', caseSensitive: false),
      'Name',
    );
    // Name with trailing chars
    fixed = fixed.replaceAll(
      RegExp(r'Name[:\s]*', caseSensitive: false),
      'Name ',
    );

    // === FIX DOB/DOE VARIATIONS ===
    fixed = fixed.replaceAll(RegExp(r'D[O0o]B', caseSensitive: false), 'DOB');
    fixed = fixed.replaceAll(RegExp(r'D[O0o]E', caseSensitive: false), 'DOE');
    // Date of Birth variations
    fixed = fixed.replaceAll(
      RegExp(r'Date\s+[o0]f\s+Birth', caseSensitive: false),
      'Date of Birth',
    );
    // Valid Till variations
    fixed = fixed.replaceAll(
      RegExp(r'Valid\s+Till?', caseSensitive: false),
      'Valid Till',
    );

    // === FIX NUMBER CONFUSIONS (do after label fixes) ===
    fixed = fixed.replaceAll(RegExp(r'\bO(?=\d)'), '0'); // O to 0 before digits
    fixed = fixed.replaceAll(RegExp(r'(?<=\d)O\b'), '0'); // O to 0 after digits
    fixed = fixed.replaceAll(RegExp(r'(?<=\d)o\b'), '0'); // o to 0 after digits
    fixed = fixed.replaceAll(
      RegExp(r'(?<=\d)l(?=\d)'),
      '1',
    ); // lowercase l to 1 between digits
    fixed = fixed.replaceAll(
      RegExp(r'(?<=\d)I(?=\d)'),
      '1',
    ); // I to 1 between digits

    // === FIX TN PREFIX CONFUSIONS ===
    fixed = fixed.replaceAll(
      RegExp(r'TN(\d)[Oo](\d)', caseSensitive: false),
      r'TN$10$2',
    );
    fixed = fixed.replaceAll(
      RegExp(r'TN[Oo](\d)', caseSensitive: false),
      r'TN0$1',
    );
    // T|N → TN
    fixed = fixed.replaceAll(RegExp(r'T[|I1]N', caseSensitive: false), 'TN');

    // === FIX DATE SEPARATORS ===
    fixed = fixed.replaceAll(
      RegExp(r'(\d{2})[./](\d{2})[./](\d{4})'),
      r'$1-$2-$3',
    );

    return fixed;
  }

  /// Extract text with block-level details (for advanced parsing)
  static Future<Map<String, dynamic>> extractTextWithBlocks(
    InputImage inputImage,
  ) async {
    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      final blocks = <Map<String, dynamic>>[];

      for (TextBlock block in recognizedText.blocks) {
        final blockData = {
          'text': block.text,
          'boundingBox': {
            'left': block.boundingBox.left,
            'top': block.boundingBox.top,
            'right': block.boundingBox.right,
            'bottom': block.boundingBox.bottom,
          },
          'lines': block.lines
              .map((line) => {'text': line.text, 'confidence': line.confidence})
              .toList(),
        };
        blocks.add(blockData);
      }

      return {'fullText': recognizedText.text, 'blocks': blocks};
    } catch (e) {
      throw Exception('Failed to extract text with blocks: $e');
    }
  }

  /// Validate image quality before processing
  static Future<Map<String, dynamic>> validateImageQuality(
    InputImage inputImage,
  ) async {
    // Basic validation - can be enhanced
    return {'isValid': true, 'warnings': <String>[]};
  }

  /// Check if image dimensions meet minimum requirements
  static bool checkImageDimensions(int width, int height) {
    const minWidth = 800;
    const minHeight = 500;
    return width >= minWidth && height >= minHeight;
  }

  /// Dispose of resources
  static Future<void> dispose() async {
    await _textRecognizer.close();
  }
}
