import 'package:flutter_test/flutter_test.dart';
import 'package:scan_to_pay/scan_to_pay.dart';

void main() {
  group('AccountNumberExtractor', () {
    final extractor = AccountNumberExtractor();

    test('extracts a clean 10-digit NUBAN', () {
      expect(
        extractor.extractFromText('Please send to 0123456789 at Zenith Bank'),
        '0123456789',
      );
    });

    test('ignores 11-digit Nigerian mobile numbers', () {
      expect(
        extractor.extractFromText('Call me on 08023456789 first'),
        isNull,
      );
    });

    test('handles digit/letter transliteration', () {
      // "O" -> 0, lowercase "l" -> 1
      expect(
        extractor.extractFromText('Acct O12345678l at UBA'),
        '0123456781',
      );
    });
  });

  group('DefaultNigerianBankResolver', () {
    final resolver = DefaultNigerianBankResolver();

    test('detects Premium Trust via fuzzy match', () async {
      final bank = await resolver.resolve(
        accountNumber: '0123456789',
        rawOcrText: 'PremiumTrust Bank account 0123456789',
      );
      expect(bank?.name, 'Premium Trust Bank');
    });

    test('detects Zenith by direct contains', () async {
      final bank = await resolver.resolve(
        accountNumber: '0123456789',
        rawOcrText: 'ZENITH BANK plc 0123456789',
      );
      expect(bank?.name, 'Zenith Bank');
    });

    test('falls back to null when nothing matches', () async {
      final bank = await resolver.resolve(
        accountNumber: '0123456789',
        rawOcrText: 'random receipt text with no bank',
      );
      expect(bank, isNull);
    });

    test('exposes known bank names', () {
      expect(resolver.knownBankNames, isNotEmpty);
      expect(resolver.knownBankNames, contains('Zenith Bank'));
    });
  });

  group('ScanResult', () {
    test('copyWith updates only provided fields', () {
      const original = ScanResult(accountNumber: '0123456789');
      final updated = original.copyWith(confidence: 0.9);
      expect(updated.accountNumber, original.accountNumber);
      expect(updated.confidence, 0.9);
    });
  });
}
