import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';

/// On-device QR/barcode scan from a photo (Android/iOS).
Future<String> scanBarcodeFromImage(String path) async {
  final scanner = BarcodeScanner(formats: [BarcodeFormat.qrCode]);
  try {
    final barcodes = await scanner.processImage(
      InputImage.fromFilePath(path),
    );
    for (final b in barcodes) {
      final v = b.rawValue;
      if (v != null && v.isNotEmpty) return v;
    }
    return '';
  } finally {
    await scanner.close();
  }
}
