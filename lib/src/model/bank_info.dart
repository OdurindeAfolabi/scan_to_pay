import 'package:meta/meta.dart';

/// Immutable description of a bank returned by a [BankResolver].
@immutable
class BankInfo {
  const BankInfo({
    required this.name,
    this.code,
    this.metadata = const <String, Object?>{},
  });

  /// Human-readable bank name (e.g. "Premium Trust Bank").
  final String name;

  /// CBN / switch bank code if known (e.g. NIP code). Optional.
  final String? code;

  /// Free-form metadata for host apps to carry through (logos, aliases, …).
  final Map<String, Object?> metadata;

  BankInfo copyWith({
    String? name,
    String? code,
    Map<String, Object?>? metadata,
  }) {
    return BankInfo(
      name: name ?? this.name,
      code: code ?? this.code,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BankInfo && other.name == name && other.code == code;

  @override
  int get hashCode => Object.hash(name, code);

  @override
  String toString() => 'BankInfo(name: $name, code: $code)';
}
