import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// On-device OCR (Android/iOS) for medicine strips, notices, bills.
Future<String> recognizeTextFromImage(String path) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(
      InputImage.fromFilePath(path),
    );
    return result.text;
  } finally {
    await recognizer.close();
  }
}
