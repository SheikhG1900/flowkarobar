// FlowKarobar Widget Tests

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flowkarobar/main.dart';

void main() {
  testWidgets('FlowKarobar app loads', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const ProviderScope(
        child: FlowKarobarApp(),
      ),
    );

    // Verify that the app title is displayed
    expect(find.text('FlowKarobar'), findsWidgets);
  });
}
