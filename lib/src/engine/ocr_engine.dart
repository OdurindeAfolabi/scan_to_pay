import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Thin wrapper around ML Kit's [TextRecognizer] so the orchestrator
/// can mock it in tests without pulling the plugin.
class OcrEngine {
  OcrEngine({TextRecognizer? recognizer})
      : _recognizer =
            recognizer ?? TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<RecognizedText> process(InputImage image) =>
      _recognizer.processImage(image);

  Future<void> dispose() => _recognizer.close();
}
