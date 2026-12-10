# Platform & Security Rules

- **Native Config Stability**: Do not modify Gradle configuration (`android/app/build.gradle*`, `android/build.gradle*`), `AndroidManifest.xml`, iOS `Info.plist`, or `minSdk`/`targetSdk` without a clear, verified requirement.
- **Hardware & Permissions**: When adding permissions (e.g., Android 12+ `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, or location permissions for thermal ESC/POS printing), verify each permission is strictly required for the target SDK and document why in the PR/context.
- **No Hardcoded Secrets**: Never hardcode API keys, PowerSync tokens, JWT secrets, or signing credentials in Dart source files or committed configuration files. Use `--dart-define` or secure runtime configuration.
- **Financial & PII Safety**: Never log customer PII, auth tokens, or full payment payloads via `print()` or crash-reporting hooks.
