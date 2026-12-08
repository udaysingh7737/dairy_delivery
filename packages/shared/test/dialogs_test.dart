import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  testWidgets('confirmDialog: true only when the confirm button is tapped', (tester) async {
    bool? answer;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => answer = await confirmSignOut(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answer, false);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
    await tester.pumpAndSettle();
    expect(answer, true);
  });

  testWidgets('DoubleBackToExit: first back shows the hint instead of closing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: const Scaffold(body: DoubleBackToExit(child: Text('home')))),
    );
    await tester.binding.handlePopRoute(); // the Android Back button
    await tester.pump();
    expect(find.text('Press back again to exit'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);
  });
}
