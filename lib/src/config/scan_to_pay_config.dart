import 'package:meta/meta.dart';

import '../model/scan_result.dart';
import '../resolver/bank_resolver.dart';
import '../resolver/default_bank_resolver.dart';
import 'scan_to_pay_analytics_delegate.dart';
import 'scan_to_pay_theme.dart';

/// Host-supplied callback invoked when the SDK has locked on an account
/// number and the user has confirmed it from the bottom sheet.
///
/// This is the ONLY contract the SDK uses to hand control back to the
/// host app. The SDK never decides what happens next (navigation, API
/// calls, pinpads, …) — that is always the host app's responsibility.
typedef OnAccountResolved = Future<void> Function(ScanResult result);

/// Optional error sink. When unspecified errors are forwarded to
/// [ScanToPayAnalyticsDelegate.onError] (if provided) and then
/// rethrown in debug builds.
typedef ScanToPayErrorHandler = void Function(Object error, StackTrace stackTrace);

/// The single configuration object every host app constructs to drive
/// the SDK.
///
/// Defaults mirror the production values used in the Blayzz_Pay
/// `optimized_scanner_screen` and the PremiumMobile `ScanToPayScannerScreen`
/// (600 ms throttle, 3 required confirmations, gallery enabled, etc.).
@immutable
class ScanToPayConfig {
  ScanToPayConfig({
    required this.onAccountResolved,
    this.theme = const ScanToPayTheme(),
    BankResolver? bankResolver,
    this.onError,
    this.analyticsDelegate,
    this.requiredConfirmations = 3,
    this.processInterval = const Duration(milliseconds: 600),
    this.enableGalleryPicker = true,
    this.hintMessages = const <String>[
      'Align account number inside the frame',
      'Hold steady — scanning…',
      'Ensure the digits are well-lit',
      'Avoid glare and reflections',
    ],
    this.focusRefreshInterval = const Duration(seconds: 2),
    this.minAccountLength = 10,
    this.maxAccountLength = 10,
  })  : assert(requiredConfirmations >= 1,
            'requiredConfirmations must be at least 1'),
        assert(minAccountLength <= maxAccountLength,
            'minAccountLength must be <= maxAccountLength'),
        bankResolver = bankResolver ?? DefaultNigerianBankResolver();

  /// Visual + widget-slot contract. See [ScanToPayTheme].
  final ScanToPayTheme theme;

  /// Injected bank-lookup contract. Defaults to [DefaultNigerianBankResolver]
  /// when the host app does not provide one. Host apps are free to compose
  /// their own resolvers (remote-first, cache-first, custom) — see
  /// [ChainedBankResolver].
  final BankResolver bankResolver;

  /// Required. Invoked after the user taps "Continue" on the account
  /// confirmation sheet.
  final OnAccountResolved onAccountResolved;

  /// Optional. Invoked when the SDK catches a non-fatal error (camera
  /// init, frame decode, recognizer, resolver). When omitted, errors
  /// surface via [ScanToPayAnalyticsDelegate.onError] (if set) or are
  /// rethrown in debug builds.
  final ScanToPayErrorHandler? onError;

  /// Optional telemetry sink.
  final ScanToPayAnalyticsDelegate? analyticsDelegate;

  /// Number of frames the same candidate account number must appear in
  /// before the orchestrator locks.
  final int requiredConfirmations;

  /// Minimum spacing between OCR frames processed by the pipeline.
  /// Lower = snappier but more CPU/battery.
  final Duration processInterval;

  /// When true, the default scanner UI exposes a gallery-pick button
  /// that feeds the same pipeline from a static image.
  final bool enableGalleryPicker;

  /// Rotating hint strings shown under the viewfinder while searching.
  final List<String> hintMessages;

  /// How often the SDK asks the camera to refocus. Disabled when zero.
  final Duration focusRefreshInterval;

  /// Inclusive bounds of the digit-run the extractor accepts. Nigerian
  /// NUBAN is exactly 10, which is the default on both edges.
  final int minAccountLength;
  final int maxAccountLength;
}
