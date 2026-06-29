import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Service for ML Kit Text Recognition
class MLKitService {
  static final _textRecognizer = TextRecognizer();

  /// Extract text from InputImage using Google ML Kit
  static Future<String> extractText(InputImage inputImage) async {
    try {
      final RecognizedText recognizedText = await _textRecognizer.processImage(
        inputImage,
      );

      // Return raw text from all text blocks
      return recognizedText.text;
    } catch (e) {
      throw Exception('Failed to extract text from image: $e');
    }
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
