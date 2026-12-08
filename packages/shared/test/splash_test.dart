import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  testWidgets('splash shows the app name, then reveals the app after the minimum time', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: const Text('APP HOME'),
        builder: (context, child) => SplashGate(title: 'Dairy Fresh', tagline: 'Tagline', minimum: const Duration(seconds: 2), child: child),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Dairy Fresh'), findsOneWidget);

    // Past the minimum + the 400 ms fade: the splash is transparent and stops blocking taps.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    final fade = tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity));
    expect(fade.opacity, 0);
    expect(find.text('APP HOME'), findsOneWidget);
  });
}
