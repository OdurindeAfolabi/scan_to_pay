import 'package:flutter/material.dart';

import '../model/scan_result.dart';
import '../ui/scan_viewfinder.dart';

/// Signature for host apps that want to completely replace the SDK's
/// default viewfinder while still getting live orchestrator state.
typedef ScanViewfinderBuilder = Widget Function(
  BuildContext context,
  ScanViewfinderState state,
);

/// Signature for host apps that want to completely replace the SDK's
/// default account-found bottom sheet.
typedef AccountSheetBuilder = Widget Function(
  BuildContext context,
  ScanResult result, {
  required VoidCallback onConfirm,
  required VoidCallback onRescan,
});

/// Visual contract the host app signs. Every field has a sensible
/// default that matches the Blayzz_Pay / PremiumMobile production look.
@immutable
class ScanToPayTheme {
  const ScanToPayTheme({
    this.accentColor = const Color(0xFFD32F2F),
    this.backgroundColor = Colors.black,
    this.overlayColor = Colors.black,
    this.overlayOpacity = 0.65,
    this.primaryTextColor = Colors.white,
    this.secondaryTextColor = const Color(0xFFB5B5B5),
    this.sheetBackgroundColor = const Color(0xFF0F0F0F),
    this.fontFamily,
    this.fontFamilyPackage,
    this.cornerRadius = 28,
    this.viewfinderBuilder,
    this.accountSheetBuilder,
    this.title = 'Scan to Pay',
  });

  final Color accentColor;
  final Color backgroundColor;
  final Color overlayColor;
  final double overlayOpacity;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color sheetBackgroundColor;

  /// Optional font family applied to SDK-rendered text. When [fontFamilyPackage]
  /// is provided the family is loaded from the host package's asset bundle.
  final String? fontFamily;
  final String? fontFamilyPackage;

  final double cornerRadius;

  /// Optional slot letting host apps swap the viewfinder entirely.
  final ScanViewfinderBuilder? viewfinderBuilder;

  /// Optional slot letting host apps swap the account-found sheet entirely.
  final AccountSheetBuilder? accountSheetBuilder;

  /// App bar title shown on the default scanner view.
  final String title;

  TextStyle textStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      package: fontFamilyPackage,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? primaryTextColor,
    );
  }
}
