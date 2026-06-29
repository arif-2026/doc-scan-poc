import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../controllers/license_scanner_controller.dart';
import 'result_view.dart';

/// Scanner view with camera and image picker options
class ScannerView extends StatelessWidget {
  const ScannerView({super.key});

  @override
  Widget build(BuildContext context) {
    // Initialize controller
    final controller = Get.put(LicenseScannerController());

    return Scaffold(
      appBar: AppBar(
        title: const Text('License Scanner'),
        backgroundColor: Colors.blue,
      ),
      body: Obx(() {
        if (controller.isScanning.value) {
          return _buildLoadingView(controller);
        }
        return _buildMainView(context, controller);
      }),
    );
  }

  Widget _buildLoadingView(LicenseScannerController controller) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Obx(
            () => Text(
              controller.processingStage.value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainView(
    BuildContext context,
    LicenseScannerController controller,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // App header
          const Icon(Icons.credit_card, size: 80, color: Colors.blue),
          const SizedBox(height: 16),
          const Text(
            'Multi-Country License Scanner',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Supports: 🇲🇾 Malaysia • 🇦🇺 Victoria • 🇦🇺 Western Australia • 🇮🇳 Tamil Nadu',
            style: TextStyle(fontSize: 14, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),

          // Camera button
          ElevatedButton.icon(
            onPressed: () =>
                _pickImage(context, controller, ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Take Photo'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
          const SizedBox(height: 16),

          // Gallery button
          ElevatedButton.icon(
            onPressed: () =>
                _pickImage(context, controller, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: const Text('Choose from Gallery'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade300,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 18),
            ),
          ),
          const SizedBox(height: 32),

          // Error message
          Obx(() {
            if (controller.errorMessage.value.isNotEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        controller.errorMessage.value,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              );
            }
            return const SizedBox.shrink();
          }),

          // Instructions
          const SizedBox(height: 48),
          const Text(
            'Tips for best results:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildTip('• Ensure good lighting'),
          _buildTip('• Keep card flat (not held in hand)'),
          _buildTip('• Avoid glare on hologram areas'),
          _buildTip('• Capture entire card in frame'),
          _buildTip('• Use high resolution (min 800x500px)'),
        ],
      ),
    );
  }

  Widget _buildTip(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, color: Colors.grey),
      ),
    );
  }

  Future<void> _pickImage(
    BuildContext context,
    LicenseScannerController controller,
    ImageSource source,
  ) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 90,
      );

      if (image == null) return;

      // Create InputImage from path
      final inputImage = InputImage.fromFilePath(image.path);

      // Process the image
      await controller.processImage(inputImage);

      // Navigate to result if successful
      if (controller.shouldShowResult) {
        Get.to(() => const ResultView());
      }
    } catch (e) {
      controller.errorMessage.value = 'Failed to process image: $e';
    }
  }
}
