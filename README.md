# Multi-Country OCR License Scanner 🌍

A Flutter application that extracts and parses driver's license information from images using **Google ML Kit Text Recognition** and **GetX State Management**.

## 🎯 Features

- **Multi-country support** for 4 license formats:
  - 🇲🇾 Malaysia — Lesen Memandu
  - 🇦🇺 Victoria, Australia — VicRoads
  - 🇦🇺 Western Australia — Department of Transport
  - 🇮🇳 Tamil Nadu, India — Union of India DL

- **Automatic country detection** using anchor keywords
- **Intelligent field parsing** with country-specific regex patterns
- **Confidence scoring** (High/Medium/Low) for scan quality
- **Real-time OCR** using device camera or gallery images
- **GetX reactive state management** for smooth UX
- **Copy to clipboard** functionality
- **View raw OCR text** for debugging

---

## 📁 Project Structure

```
lib/
├── controllers/
│   └── license_scanner_controller.dart   # GetX Controller with processImage()
├── models/
│   └── parsed_license.dart                # Data model for all license types
├── parsers/
│   ├── base_parser.dart                   # Abstract parser + ParserFactory
│   ├── malaysia_parser.dart               # 🇲🇾 MY regex patterns
│   ├── vic_australia_parser.dart          # 🇦🇺 VIC regex patterns
│   ├── wa_australia_parser.dart           # 🇦🇺 WA regex patterns
│   └── india_tn_parser.dart               # 🇮🇳 TN regex patterns
├── services/
│   └── mlkit_service.dart                 # ML Kit text extraction wrapper
├── utils/
│   └── country_detector.dart              # Anchor keyword detection
└── views/
    ├── scanner_view.dart                  # Camera/Gallery picker UI
    └── result_view.dart                   # Parsed data display with confidence
```

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK ≥ 3.12.0
- Dart SDK
- Android Studio / Xcode (for platform-specific builds)

### Installation

1. **Install dependencies**
   ```bash
   flutter pub get
   ```

2. **Platform-specific setup**

   **Android:**
   - Minimum SDK version is already set to 21 in `android/app/build.gradle`
   - Camera & storage permissions are configured in `AndroidManifest.xml`

   **iOS:**
   - Minimum iOS version: 12.0 (configured in `ios/Podfile`)
   - Camera & photo library permissions are set in `Info.plist`

3. **Run the app**
   ```bash
   flutter run
   ```

---

## 🧠 How It Works

### 1. Image Capture
User takes a photo or selects from gallery using `image_picker`.

### 2. Text Extraction
```dart
final text = await MLKitService.extractText(inputImage);
```
Google ML Kit extracts raw text from the license image.

### 3. Country Detection
```dart
final country = CountryDetector.detect(text);
// Returns: 'MY', 'AU_VIC', 'AU_WA', 'IN_TN', or 'UNKNOWN'
```
Anchor keywords like `LESEN MEMANDU`, `VICROADS`, etc., identify the country.

### 4. Field Parsing
```dart
final parser = ParserFactory.getParser(country);
final license = parser.parse(text);
```
Country-specific regex patterns extract fields like name, license number, expiry, etc.

### 5. Confidence Scoring
```dart
final confidence = calculateConfidence(license);
// Score: 0.0 (0%) to 1.0 (100%)
```
- **≥ 85%** = High confidence ✅
- **60-84%** = Medium confidence ⚠️
- **< 60%** = Low confidence ❌ (suggest rescan)

---

## 📊 Supported Fields

| Field | 🇲🇾 MY | 🇦🇺 VIC | 🇦🇺 WA | 🇮🇳 TN |
|---|:---:|:---:|:---:|:---:|
| **Full Name** | ✅ | ✅ | ✅ | ✅ |
| **License Number** | ✅ | ✅ (9-digit) | ✅ (7-digit) | ✅ (TN##) |
| **IC/Identity Number** | ✅ (12-digit) | ❌ | ❌ | ❌ |
| **Date of Birth** | ✅ | ✅ | ✅ | ✅ |
| **Expiry Date** | ✅ | ✅ | ✅ | ✅ |
| **Issue Date** | ✅ | ❌ | ❌ | ✅ |
| **Address** | ✅ | ✅ | ✅ | ✅ |
| **License Class** | ✅ | ❌ | ✅ | ❌ |
| **Father/Guardian** | ❌ | ❌ | ❌ | ✅ |
| **Blood Group** | ❌ | ❌ | ❌ | ✅ |
| **Nationality** | ✅ | ❌ | ❌ | ❌ |

---

## 🎯 Accuracy Expectations

| Country | Expected Accuracy | Notes |
|---|---|---|
| 🇲🇾 Malaysia | **82-88%** | Hologram + bilingual labels reduce OCR |
| 🇦🇺 VIC Australia | **88-93%** | Clean layout, high contrast |
| 🇦🇺 WA Australia | **85-90%** | Swan hologram causes mild interference |
| 🇮🇳 Tamil Nadu | **80-86%** | Worn cards, chip glare, QR noise |

> **Overall target: ~85% across all formats**

---

## 📸 Tips for Best Results

- ✅ Ensure **good lighting** (natural/bright indoor)
- ✅ Keep card **flat** (not held in hand)
- ✅ Avoid **glare** on hologram areas
- ✅ Capture **entire card** in frame
- ✅ Use **high resolution** (min 800x500px)
- ❌ Avoid compressed images (WhatsApp quality)

---

## 📦 Dependencies

```yaml
dependencies:
  get: ^4.6.6                             # State management
  google_mlkit_text_recognition: ^0.13.0  # OCR
  image_picker: ^1.1.2                    # Image selection
  camera: ^0.11.0                         # Camera access
  intl: ^0.19.0                           # Date formatting
  permission_handler: ^11.3.1             # Runtime permissions
```

---

## 🛠️ Usage Example

```dart
// Initialize controller
final controller = Get.put(LicenseScannerController());

// Process image
final inputImage = InputImage.fromFilePath(imagePath);
await controller.processImage(inputImage);

// Access results
final license = controller.parsedLicense.value;
print('Name: ${license?.fullName}');
print('License: ${license?.licenseNumber}');
print('Confidence: ${(license?.confidence ?? 0) * 100}%');
```

---

## 👨‍💻 Author

**NEOVAULT** — Flutter License Scanner POC  
Built with Flutter + ML Kit + GetX

---

**Note:** This is a proof-of-concept (POC) application. For production use, add proper error handling, logging, analytics, and security measures.

