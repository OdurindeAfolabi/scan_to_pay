import 'package:meta/meta.dart';

import 'bank_info.dart';

/// Final payload the SDK hands back to the host app after the scanner
/// confirms an account number.
///
/// Mirrors the production shape used in Blayzz_Pay and PremiumMobile,
/// plus first-class debug fields (confidence, raw OCR text) so host apps
/// can feed their own analytics.
@immutable
class ScanResult {
  const ScanResult({
    required this.accountNumber,
    this.accountName,
    this.bank,
    this.rawOcrText = '',
    this.confidence = 0,
    this.confirmationCount = 0,
  });

  /// 10-digit NUBAN account number locked by the orchestrator.
  final String accountNumber;

  /// Best-effort account holder name extracted from the OCR text. Optional.
  final String? accountName;

  /// Bank resolved by the active [BankResolver]. May be null if the
  /// resolver could not identify a bank.
  final BankInfo? bank;

  /// Concatenated OCR text from post-lock frames (and fallbacks). Host
  /// apps should treat this as a debug/analytics signal, not as UI copy.
  final String rawOcrText;

  /// Aggregated confidence score in [0, 1] derived from the handwriting
  /// validator across locking frames.
  final double confidence;

  /// How many times the winning account number was observed before
  /// locking. Always `>= requiredConfirmations` of the active config.
  final int confirmationCount;

  ScanResult copyWith({
    String? accountNumber,
    String? accountName,
    BankInfo? bank,
    String? rawOcrText,
    double? confidence,
    int? confirmationCount,
  }) {
    return ScanResult(
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      bank: bank ?? this.bank,
      rawOcrText: rawOcrText ?? this.rawOcrText,
      confidence: confidence ?? this.confidence,
      confirmationCount: confirmationCount ?? this.confirmationCount,
    );
  }

  @override
  String toString() =>
      'ScanResult(accountNumber: $accountNumber, bank: ${bank?.name}, '
      'accountName: $accountName, confidence: ${confidence.toStringAsFixed(2)}, '
      'confirmationCount: $confirmationCount)';
}
