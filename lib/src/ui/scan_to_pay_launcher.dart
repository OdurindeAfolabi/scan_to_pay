import 'package:flutter/material.dart';

import '../config/scan_to_pay_config.dart';
import '../model/scan_result.dart';
import 'scan_to_pay_view.dart';

/// Entry point a host app uses to open the scanner.
///
/// Example:
/// ```dart
/// ScanToPayLauncher.push(
///   context,
///   config: ScanToPayConfig(
///     theme: const ScanToPayTheme(accentColor: Color(0xFFD32F2F)),
///     onAccountResolved: (ScanResult result) async {
///       await Navigator.of(context).push(
///         MaterialPageRoute(builder: (_) => TransferConfirmPage(result: result)),
///       );
///     },
///   ),
/// );
/// ```
class ScanToPayLauncher {
  const ScanToPayLauncher._();

  /// Push the scanner onto the current navigator stack. Returns the
  /// confirmed [ScanResult] when the user continues from the sheet,
  /// or null if they cancelled or dismissed.
  static Future<ScanResult?> push(
    BuildContext context, {
    required ScanToPayConfig config,
    RouteSettings? settings,
    bool fullscreenDialog = true,
  }) {
    return Navigator.of(context).push<ScanResult?>(
      MaterialPageRoute<ScanResult?>(
        fullscreenDialog: fullscreenDialog,
        settings: settings ??
            const RouteSettings(name: '/scan_to_pay'),
        builder: (_) => ScanToPayView(config: config),
      ),
    );
  }
}
