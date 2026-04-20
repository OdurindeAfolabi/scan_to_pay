import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../model/bank_info.dart';
import 'bank_resolver.dart';

/// Signature for parsing a remote JSON response into a list of [BankInfo].
///
/// The default parser expects a JSON array of objects with `name` and
/// optional `code`, but host apps can provide anything (e.g. the
/// PremiumMobile `GetBanksCall` shape with `bankName` / `bankCode`).
typedef RemoteBankParser = List<BankInfo> Function(dynamic decodedBody);

/// HTTP-backed resolver modeled after PremiumMobile's `ScanBankService`:
/// prefetches once, caches in memory, resolves by searching the cached
/// list against the OCR text with the same fuzzy strategy used by
/// [DefaultNigerianBankResolver].
class RemoteBankResolver extends BankResolver {
  RemoteBankResolver({
    required this.uri,
    this.headers = const <String, String>{},
    this.timeout = const Duration(seconds: 8),
    RemoteBankParser? parser,
    http.Client? client,
  })  : _parser = parser ?? _defaultParser,
        _client = client ?? http.Client();

  final Uri uri;
  final Map<String, String> headers;
  final Duration timeout;
  final RemoteBankParser _parser;
  final http.Client _client;

  List<BankInfo> _cache = const <BankInfo>[];
  Future<void>? _prefetchFuture;

  static List<BankInfo> _defaultParser(dynamic decoded) {
    if (decoded is! List) return const <BankInfo>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map((m) => BankInfo(
              name: (m['name'] ?? m['bankName'] ?? '').toString(),
              code: (m['code'] ?? m['bankCode'])?.toString(),
            ))
        .where((b) => b.name.isNotEmpty)
        .toList(growable: false);
  }

  @override
  List<String> get knownBankNames =>
      _cache.map((b) => b.name).toList(growable: false)..sort();

  @override
  Future<void> prefetch() {
    return _prefetchFuture ??= _load();
  }

  Future<void> _load() async {
    try {
      final response = await _client
          .get(uri, headers: headers)
          .timeout(timeout);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        _cache = _parser(decoded);
      }
    } catch (_) {
      // Swallow — remote resolution is best-effort. Host apps that want
      // hard failure can wrap this resolver or subclass it.
    }
  }

  @override
  Future<void> invalidate() async {
    _prefetchFuture = null;
    _cache = const <BankInfo>[];
  }

  @override
  Future<BankInfo?> resolve({
    required String accountNumber,
    required String rawOcrText,
  }) async {
    if (_cache.isEmpty) {
      await prefetch();
    }
    if (_cache.isEmpty || rawOcrText.isEmpty) return null;

    final upper = rawOcrText.toUpperCase();
    final normalized =
        upper.replaceAll(RegExp(r'[|]'), 'I').replaceAll('0', 'O');

    final sorted = _cache.toList()
      ..sort((a, b) => b.name.length.compareTo(a.name.length));

    for (final bank in sorted) {
      final key = bank.name.toUpperCase();
      if (upper.contains(key) || normalized.contains(key)) {
        return bank;
      }
    }
    return null;
  }

  /// Lookup a cached bank by its human-readable name.
  BankInfo? findByName(String name) {
    final target = name.trim().toLowerCase();
    for (final bank in _cache) {
      if (bank.name.toLowerCase() == target) return bank;
    }
    return null;
  }
}
