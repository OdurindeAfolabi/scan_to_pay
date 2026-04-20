import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// NUBAN-style account-number extractor that mirrors the production
/// `SmartScanService.extractAccountNumber` used in Blayzz_Pay and
/// PremiumMobile.
///
/// Pipeline:
///   1. Tiered cleaning of the full OCR text (light → moderate → transliterate)
///   2. Digit-run regex with look-arounds to avoid matching inside longer runs
///   3. Context scoring (bonus when keywords like "account", "nuban" appear nearby)
///   4. Block / line / element fallbacks + line concatenations
///
/// Stateless — safe to call concurrently.
class AccountNumberExtractor {
  AccountNumberExtractor({
    this.minAccountLength = 10,
    this.maxAccountLength = 10,
  });

  final int minAccountLength;
  final int maxAccountLength;

  /// Returns the best account-number candidate extracted from a
  /// [RecognizedText] frame or null if nothing survived the filters.
  String? extractFromRecognized(RecognizedText recognized) {
    final raw = recognized.text;
    if (raw.length < 3) return null;

    final fromFull = extractFromText(raw);
    if (fromFull != null) return fromFull;

    final blockTexts = <String>[];
    for (final block in recognized.blocks) {
      blockTexts.add(block.text);
      for (final line in block.lines) {
        blockTexts.add(line.text);
        for (final element in line.elements) {
          blockTexts.add(element.text);
        }
      }
      blockTexts.add(block.lines.map((l) => l.text).join(' '));
    }
    return extractFromBlocks(blockTexts);
  }

  /// Extract from arbitrary text using the tiered cleaning strategy.
  String? extractFromText(String text) {
    final candidates = <_Candidate>[];
    _collect(candidates, _lightClean(text), 'light');
    _collect(candidates, _moderateClean(text), 'moderate');
    _collect(candidates, _transliterate(text), 'translit');

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.first.digits;
  }

  /// Tier-scan a list of short text fragments. First accepted digit-run wins.
  String? extractFromBlocks(Iterable<String> blockTexts) {
    for (final fragment in blockTexts) {
      final extracted = extractFromText(fragment);
      if (extracted != null) return extracted;
    }
    return null;
  }

  void _collect(
    List<_Candidate> out,
    String cleaned,
    String tier,
  ) {
    final pattern = RegExp(
      minAccountLength == maxAccountLength
          ? r'(?<!\d)(\d{' + minAccountLength.toString() + r'})(?!\d)'
          : r'(?<!\d)(\d{' +
              minAccountLength.toString() +
              r',' +
              maxAccountLength.toString() +
              r'})(?!\d)',
    );

    for (final match in pattern.allMatches(cleaned)) {
      final digits = match.group(1)!;
      if (!_isValidCandidate(digits)) continue;

      final score = _scoreCandidate(
        digits: digits,
        tier: tier,
        context: cleaned,
        start: match.start,
        end: match.end,
      );
      out.add(_Candidate(digits: digits, score: score));
    }
  }

  static String _lightClean(String text) =>
      text.replaceAll(RegExp(r'[\s]+'), ' ').trim();

  static String _moderateClean(String text) {
    return text
        .replaceAll(RegExp(r'[\.,\-_/\\|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// OCR digit/letter confusion map used in the production extractor.
  static String _transliterate(String text) {
    final buf = StringBuffer();
    for (final ch in text.split('')) {
      switch (ch) {
        case 'O':
        case 'o':
        case 'Q':
          buf.write('0');
          break;
        case 'l':
        case 'I':
        case '|':
          buf.write('1');
          break;
        case 'Z':
          buf.write('2');
          break;
        case 'S':
        case 's':
          buf.write('5');
          break;
        case 'B':
          buf.write('8');
          break;
        case 'g':
        case 'q':
          buf.write('9');
          break;
        default:
          buf.write(ch);
      }
    }
    return buf.toString();
  }

  bool _isValidCandidate(String digits) {
    if (digits.length < minAccountLength || digits.length > maxAccountLength) {
      return false;
    }
    if (RegExp(r'^(\d)\1+$').hasMatch(digits)) return false;
    if (RegExp(r'^19\d{2}|^20\d{2}').hasMatch(digits) && digits.length == 4) {
      return false;
    }
    if (digits.length == 11 && RegExp(r'^0[7-9]').hasMatch(digits)) {
      return false;
    }
    return true;
  }

  double _scoreCandidate({
    required String digits,
    required String tier,
    required String context,
    required int start,
    required int end,
  }) {
    var score = switch (tier) {
      'light' => 3.0,
      'moderate' => 2.0,
      'translit' => 1.0,
      _ => 0.0,
    };

    final windowStart = (start - 32).clamp(0, context.length);
    final windowEnd = (end + 16).clamp(0, context.length);
    final window = context.substring(windowStart, windowEnd).toUpperCase();

    const contextKeywords = <String>[
      'ACCOUNT',
      'ACCT',
      'A/C',
      'NUBAN',
      'BANK',
      'ACC NO',
      'ACCT NO',
      'NO:',
      'ACC:',
    ];
    for (final keyword in contextKeywords) {
      if (window.contains(keyword)) {
        score += 1.2;
      }
    }

    if (digits.startsWith('0') || digits.startsWith('1') ||
        digits.startsWith('2') || digits.startsWith('3')) {
      score += 0.2;
    }

    return score;
  }
}

class _Candidate {
  _Candidate({required this.digits, required this.score});
  final String digits;
  final double score;
}
