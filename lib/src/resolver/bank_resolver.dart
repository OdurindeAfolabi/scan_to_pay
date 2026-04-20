import '../model/bank_info.dart';

/// Contract for any strategy that maps a captured account number
/// (+ raw OCR text hints) to a [BankInfo].
abstract class BankResolver {
  const BankResolver();

  /// Return the bank for the given inputs, or `null` when none can be
  /// identified. Implementations MUST NOT throw for "not found" — use
  /// null. Errors should be reserved for unexpected failures.
  Future<BankInfo?> resolve({
    required String accountNumber,
    required String rawOcrText,
  });

  /// Optional hook a host app can call at screen-open time to warm caches
  /// (e.g. fetch the bank list from a backend). Default is a no-op.
  Future<void> prefetch() async {}

  /// Optional hook invoked when the host app tears the screen down.
  Future<void> invalidate() async {}

  /// Optional. Full list of bank names the resolver knows about, used
  /// by the default account-found sheet to render a bank picker.
  /// Return an empty list when unknown.
  List<String> get knownBankNames => const <String>[];
}

/// Try a list of resolvers in order; first non-null wins. Useful for
/// composing a remote resolver with the built-in fallback:
///
/// ```dart
/// final resolver = ChainedBankResolver([
///   RemoteBankResolver(uri: Uri.parse('https://api.example.com/banks')),
///   DefaultNigerianBankResolver(),
/// ]);
/// ```
class ChainedBankResolver extends BankResolver {
  ChainedBankResolver(this.resolvers);

  final List<BankResolver> resolvers;

  @override
  Future<BankInfo?> resolve({
    required String accountNumber,
    required String rawOcrText,
  }) async {
    for (final r in resolvers) {
      final match = await r.resolve(
        accountNumber: accountNumber,
        rawOcrText: rawOcrText,
      );
      if (match != null) return match;
    }
    return null;
  }

  @override
  Future<void> prefetch() async {
    await Future.wait(resolvers.map((r) => r.prefetch()));
  }

  @override
  Future<void> invalidate() async {
    await Future.wait(resolvers.map((r) => r.invalidate()));
  }

  @override
  List<String> get knownBankNames {
    final seen = <String>{};
    for (final r in resolvers) {
      seen.addAll(r.knownBankNames);
    }
    return seen.toList(growable: false)..sort();
  }
}
