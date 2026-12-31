import 'package:flutter_driver/driver_extension.dart';
import 'package:flowkarobar/main.dart' as app;

/// Debug-only entrypoint so Flutter Driver can tap, scroll, and screenshot
/// the running app. Launch with:
/// `flutter run -d windows -t test_driver/driver_main.dart`
Future<void> main() async {
  // Keep the real Windows keyboard attached. The default mock text-input
  // client lets Driver enter_text work, but physical typing only delivers
  // editing keys such as Backspace.
  enableFlutterDriverExtension(enableTextEntryEmulation: false);
  app.main();
}
