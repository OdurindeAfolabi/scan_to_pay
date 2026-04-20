## 1.0.0-rc.1

First public release candidate.

- `ScanToPayLauncher.push(context, config: …)` one-line integration.
- `ScanOrchestrator` — pure-Dart engine (no `BuildContext`, no `setState`) exposing `Stream<ScanOrchestrationState>`.
- `CameraEngine` wrapping `CameraController` with NV21/BGRA8888 + sensor-orientation handling and 2s focus refresh.
- `OcrEngine` wrapping ML Kit `TextRecognizer` (Latin).
- `HandwritingValidator` with synthetic-confidence gating (mirrors production Blayzz_Pay / PremiumMobile behaviour).
- `AccountNumberExtractor` with tiered cleaning, digit/letter transliteration, context scoring, block/line fallbacks.
- `BankResolver` abstract + `DefaultNigerianBankResolver` (built-in keyword/fuzzy matching against a packaged bank list) + `RemoteBankResolver` (HTTP, pluggable parser) + `ChainedBankResolver`.
- `ScanToPayTheme` with `viewfinderBuilder` and `accountSheetBuilder` slots for full UI override.
- Default `ScanViewfinder` + `AccountFoundSheet` matching the production scan-to-pay look.
- Gallery single-shot path via `image_picker`.
- Optional `ScanToPayAnalyticsDelegate` telemetry hook.
