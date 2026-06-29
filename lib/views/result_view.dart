import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../controllers/license_scanner_controller.dart';
import '../models/parsed_license.dart';

/// Result view displaying parsed license data
class ResultView extends StatelessWidget {
  const ResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<LicenseScannerController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Result'),
        backgroundColor: Colors.blue,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              controller.reset();
              Get.back();
            },
            tooltip: 'Scan Again',
          ),
        ],
      ),
      body: Obx(() {
        final license = controller.parsedLicense.value;
        if (license == null) {
          return const Center(child: Text('No data available'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Confidence indicator
              _buildConfidenceCard(controller),
              const SizedBox(height: 16),

              // Country badge
              _buildCountryBadge(license),
              const SizedBox(height: 24),

              // License data
              _buildDataCard(license),
              const SizedBox(height: 16),

              // Action buttons
              _buildActionButtons(context, controller, license),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildConfidenceCard(LicenseScannerController controller) {
    final confidence = controller.confidenceScore.value;
    Color bgColor;
    Color textColor;
    IconData icon;
    String message;

    if (confidence >= 0.85) {
      bgColor = Colors.green.shade50;
      textColor = Colors.green.shade700;
      icon = Icons.check_circle;
      message = 'High confidence scan';
    } else if (confidence >= 0.60) {
      bgColor = Colors.orange.shade50;
      textColor = Colors.orange.shade700;
      icon = Icons.warning;
      message = 'Medium confidence - Please verify data';
    } else {
      bgColor = Colors.red.shade50;
      textColor = Colors.red.shade700;
      icon = Icons.error;
      message = 'Low confidence - Consider rescanning';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${(confidence * 100).toStringAsFixed(1)}% accuracy',
                  style: TextStyle(color: textColor, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountryBadge(ParsedLicense license) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.flag, color: Colors.blue),
          const SizedBox(width: 8),
          Text(
            license.countryName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataCard(ParsedLicense license) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'License Details',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const Divider(height: 24),

            // === CRITICAL FIELDS (Always show for Indian licenses) ===
            // Country (for Indian licenses)
            if (license.country == 'IN_TN' ||
                license.country.toUpperCase().contains('INDIA'))
              _buildDataRow('Country', license.country, isHighlight: true),

            // Name
            if (license.fullName != null)
              _buildDataRow('Full Name', license.fullName!, isHighlight: true),

            // License/DL Number
            if (license.licenseNumber != null)
              _buildDataRow(
                license.country == 'IN_TN' || license.country.contains('INDIA')
                    ? 'DL Number'
                    : 'License Number',
                license.licenseNumber!,
                isHighlight: true,
              ),

            // Date of Birth
            if (license.dateOfBirth != null)
              _buildDataRow(
                'Date of Birth',
                license.dateOfBirth!,
                isHighlight: true,
              ),

            // Expiry Date
            if (license.expiryDate != null)
              _buildDataRow(
                'Date of Expiry',
                license.expiryDate!,
                isExpired: license.isExpired,
                isHighlight: true,
              ),

            // === OPTIONAL FIELDS (Additional information) ===
            // Divider for optional fields
            if (license.fatherName != null ||
                license.issueDate != null ||
                license.bloodGroup != null ||
                license.address != null ||
                license.identityNumber != null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(),
              ),

            // Identity Number (Malaysia)
            if (license.identityNumber != null)
              _buildDataRow('IC Number', license.identityNumber!),

            // Father Name (India)
            if (license.fatherName != null)
              _buildDataRow('Son/Daughter of', license.fatherName!),

            // Issue Date
            if (license.issueDate != null)
              _buildDataRow('Issue Date', license.issueDate!),

            // Provisional To (WA)
            if (license.provisionalTo != null)
              _buildDataRow('Provisional To', license.provisionalTo!),

            // License Class
            if (license.licenseClass != null)
              _buildDataRow('Class', license.licenseClass!),

            // License Type (VIC)
            if (license.licenseType != null)
              _buildDataRow('Type', license.licenseType!),

            // Nationality
            if (license.nationality != null)
              _buildDataRow('Nationality', license.nationality!),

            // Blood Group (India)
            if (license.bloodGroup != null)
              _buildDataRow('Blood Group', license.bloodGroup!),

            // Address
            if (license.address != null)
              _buildDataRow('Address', license.address!, isMultiline: true),
          ],
        ),
      ),
    );
  }

  Widget _buildDataRow(
    String label,
    String value, {
    bool isExpired = false,
    bool isMultiline = false,
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isHighlight ? 13 : 12,
              color: isHighlight ? Colors.blue.shade700 : Colors.grey,
              fontWeight: isHighlight ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: isHighlight ? 17 : 16,
                    fontWeight: isHighlight ? FontWeight.w600 : FontWeight.w500,
                    color: isExpired ? Colors.red : Colors.black87,
                  ),
                ),
              ),
              if (isExpired)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'EXPIRED',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.red.shade700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    LicenseScannerController controller,
    ParsedLicense license,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Copy to clipboard
        ElevatedButton.icon(
          onPressed: () => _copyToClipboard(context, license),
          icon: const Icon(Icons.copy),
          label: const Text('Copy Data'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),

        // View raw text
        OutlinedButton.icon(
          onPressed: () => _showRawText(context, controller),
          icon: const Icon(Icons.text_snippet),
          label: const Text('View Raw OCR Text'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
        const SizedBox(height: 12),

        // Scan another
        OutlinedButton.icon(
          onPressed: () {
            controller.reset();
            Get.back();
          },
          icon: const Icon(Icons.camera_alt),
          label: const Text('Scan Another'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ],
    );
  }

  void _copyToClipboard(BuildContext context, ParsedLicense license) {
    final buffer = StringBuffer();
    buffer.writeln('License Data - ${license.countryName}');
    buffer.writeln('─' * 40);

    if (license.fullName != null) buffer.writeln('Name: ${license.fullName}');
    if (license.licenseNumber != null) {
      buffer.writeln('License #: ${license.licenseNumber}');
    }
    if (license.identityNumber != null) {
      buffer.writeln('IC #: ${license.identityNumber}');
    }
    if (license.dateOfBirth != null) {
      buffer.writeln('DOB: ${license.dateOfBirth}');
    }
    if (license.fatherName != null) {
      buffer.writeln('S/o D/o: ${license.fatherName}');
    }
    if (license.issueDate != null) {
      buffer.writeln('Issued: ${license.issueDate}');
    }
    if (license.expiryDate != null) {
      buffer.writeln('Expiry: ${license.expiryDate}');
    }
    if (license.licenseClass != null) {
      buffer.writeln('Class: ${license.licenseClass}');
    }
    if (license.licenseType != null) {
      buffer.writeln('Type: ${license.licenseType}');
    }
    if (license.nationality != null) {
      buffer.writeln('Nationality: ${license.nationality}');
    }
    if (license.bloodGroup != null) {
      buffer.writeln('Blood Group: ${license.bloodGroup}');
    }
    if (license.address != null) buffer.writeln('Address: ${license.address}');

    buffer.writeln(
      '\nConfidence: ${(license.confidence * 100).toStringAsFixed(1)}%',
    );

    Clipboard.setData(ClipboardData(text: buffer.toString()));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _showRawText(BuildContext context, LicenseScannerController controller) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Raw OCR Text'),
        content: SingleChildScrollView(
          child: SelectableText(
            controller.rawText.value,
            style: const TextStyle(fontFamily: 'Courier', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: controller.rawText.value));
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Raw text copied')));
            },
            child: const Text('Copy'),
          ),
        ],
      ),
    );
  }
}
