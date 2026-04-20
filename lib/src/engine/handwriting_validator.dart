import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:meta/meta.dart';

/// Validation summary produced by [HandwritingValidator] for a single
/// OCR frame. Kept public so host apps + analytics can inspect it.
@immutable
class HandwritingValidationResult {
  const HandwritingValidationResult({
    required this.digitElements,
    required this.averageConfidence,
    required this.isReliable,
  });

  final List<TextElement> digitElements;
  final double averageConfidence;
  final bool isReliable;
}

/// Port of the `_HandwritingValidator` used in Blayzz_Pay's
/// `optimized_scanner_screen` and PremiumMobile's `ScanToPayScannerScreen`.
///
/// Assigns a synthetic confidence (`0.6`) to each element (ML Kit does
/// not always expose per-element confidence), then flags the frame
/// "reliable" when the average is `>= 0.5` OR the text is long enough
/// that we still want to try extraction.
class HandwritingValidator {
  const HandwritingValidator({
    this.minConfidence = 0.5,
    this.syntheticConfidence = 0.6,
    this.minTextLengthForFallback = 5,
  });

  final double minConfidence;
  final double syntheticConfidence;
  final int minTextLengthForFallback;

  HandwritingValidationResult validate(RecognizedText recognized) {
    final digitElements = <TextElement>[];
    var totalConfidence = 0.0;
    var count = 0;

    for (final block in recognized.blocks) {
      for (final line in block.lines) {
        for (final element in line.elements) {
          final conf = element.confidence ?? syntheticConfidence;
          totalConfidence += conf;
          count += 1;
          if (_containsDigits(element.text) && conf >= minConfidence) {
            digitElements.add(element);
          }
        }
      }
    }

    final avg = count == 0 ? 0.0 : totalConfidence / count;
    final isReliable = avg >= minConfidence ||
        recognized.text.length >= minTextLengthForFallback;

    return HandwritingValidationResult(
      digitElements: digitElements,
      averageConfidence: avg,
      isReliable: isReliable,
    );
  }

  static bool _containsDigits(String text) => RegExp(r'\d').hasMatch(text);
}
