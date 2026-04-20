import '../model/scan_result.dart';

/// Optional hook host apps supply to receive anonymised telemetry
/// about the scan flow (screen shown, scan locked, resolver latency,
/// rescan, cancel, errors).
///
/// All callbacks are fire-and-forget and MUST NOT throw. The SDK will
/// not await their return.
abstract class ScanToPayAnalyticsDelegate {
  const ScanToPayAnalyticsDelegate();

  void onScannerOpened() {}

  void onFrameProcessed({required int millis}) {}

  void onAccountCandidate({required String accountNumber, required int votes}) {}

  void onAccountLocked(ScanResult result) {}

  void onBankResolved({required String accountNumber, required String? bank}) {}

  void onResolveCalled(ScanResult result) {}

  void onRescan() {}

  void onCancel() {}

  void onError(Object error, StackTrace stackTrace) {}
}
