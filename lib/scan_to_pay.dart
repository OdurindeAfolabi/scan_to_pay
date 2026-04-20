/// Reusable scan-to-pay SDK: camera + OCR + multi-frame confirmation
/// + pluggable bank resolution + themeable UI.
///
/// Host apps integrate the SDK by constructing a [ScanToPayConfig] and
/// calling [ScanToPayLauncher.push]. Everything else (what happens after
/// an account is resolved) is entirely owned by the host app.
library;

export 'src/config/scan_to_pay_analytics_delegate.dart';
export 'src/config/scan_to_pay_config.dart';
export 'src/config/scan_to_pay_theme.dart';

export 'src/engine/account_extractor.dart' show AccountNumberExtractor;
export 'src/engine/handwriting_validator.dart'
    show HandwritingValidationResult, HandwritingValidator;
export 'src/engine/scan_orchestrator.dart';

export 'src/model/bank_info.dart';
export 'src/model/scan_result.dart';

export 'src/resolver/bank_resolver.dart';
export 'src/resolver/default_bank_resolver.dart';
export 'src/resolver/remote_bank_resolver.dart';

export 'src/ui/account_found_sheet.dart' show AccountFoundSheet;
export 'src/ui/scan_to_pay_launcher.dart';
export 'src/ui/scan_to_pay_view.dart';
export 'src/ui/scan_viewfinder.dart' show ScanViewfinder, ScanViewfinderState;
