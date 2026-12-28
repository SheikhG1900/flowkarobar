import 'package:flutter_driver/driver_extension.dart';
import 'package:flowpaisa/main.dart' as app;

/// Debug-only entrypoint so Flutter Driver can tap, scroll, and screenshot
/// the running app. Launch with:
/// `flutter run -d windows -t test_driver/driver_main.dart`
Future<void> main() async {
  enableFlutterDriverExtension();
  app.main();
}
