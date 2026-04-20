import '../internal/bank_list.dart';
import '../model/bank_info.dart';
import 'bank_resolver.dart';

/// Zero-network resolver that inspects the raw OCR text against a
/// built-in Nigerian bank list. Uses the same fuzzy strategy as the
/// Blayzz_Pay `SmartScanService.extractBankName` and PremiumMobile
/// `ScanBankService.findByName`:
///
/// 1. Upper-case search
/// 2. `|`→`I` and `0`→`O` transliteration (OCR digit/letter confusions)
/// 3. Longest-key-first direct `contains` match
/// 4. Keyword fuzzy regex fallback for multi-word keywords
class DefaultNigerianBankResolver extends BankResolver {
  DefaultNigerianBankResolver({List<BankEntry>? banks})
      : _banks = List<BankEntry>.unmodifiable(
          banks ?? kDefaultNigerianBanks,
        ),
        _banksSortedByLength = List<BankEntry>.unmodifiable(
          (banks ?? kDefaultNigerianBanks).toList()
            ..sort((a, b) => b.searchKey.length.compareTo(a.searchKey.length)),
        );

  final List<BankEntry> _banks;
  final List<BankEntry> _banksSortedByLength;

  @override
  List<String> get knownBankNames =>
      _banks.map((b) => b.displayName).toList(growable: false)..sort();

  @override
  Future<BankInfo?> resolve({
    required String accountNumber,
    required String rawOcrText,
  }) async {
    if (rawOcrText.isEmpty) return null;

    final upper = rawOcrText.toUpperCase();
    final normalized = upper.replaceAll(RegExp(r'[|]'), 'I').replaceAll('0', 'O');

    for (final bank in _banksSortedByLength) {
      if (upper.contains(bank.searchKey) ||
          normalized.contains(bank.searchKey)) {
        return _toInfo(bank);
      }
    }

    for (final bank in _banksSortedByLength) {
      for (final keyword in bank.keywords) {
        if (keyword.length < 4) continue;
        final pattern = RegExp(
          keyword.split('').map(RegExp.escape).join(r'[\s\W]*'),
          caseSensitive: false,
        );
        if (pattern.hasMatch(upper) || pattern.hasMatch(normalized)) {
          return _toInfo(bank);
        }
      }
    }

    return null;
  }

  BankInfo _toInfo(BankEntry entry) =>
      BankInfo(name: entry.displayName, code: entry.code);

  /// Lookup a known bank purely by its human-readable name, e.g. after
  /// a host app manually picks from the bank list in the confirmation
  /// sheet.
  BankInfo? findByName(String name) {
    final target = name.trim().toLowerCase();
    for (final bank in _banks) {
      if (bank.displayName.toLowerCase() == target) {
        return _toInfo(bank);
      }
    }
    return null;
  }
}
