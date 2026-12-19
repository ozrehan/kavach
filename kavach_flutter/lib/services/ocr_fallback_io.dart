import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR fallback when no Gemini key / no network.
Future<String> ocrFallbackText(String path) async {
  if (path.isEmpty) return '';
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(
      InputImage.fromFilePath(path),
    );
    return result.text.trim();
  } catch (_) {
    return '';
  } finally {
    await recognizer.close();
  }
}
