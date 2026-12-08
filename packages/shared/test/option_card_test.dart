import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('ProductKind is picked from the product name', () {
    expect(ProductKind.fromName('Curd'), ProductKind.curd);
    expect(ProductKind.fromName('Paneer 200 g'), ProductKind.paneer);
    expect(ProductKind.fromName('Desi Ghee'), ProductKind.ghee);
    expect(ProductKind.fromName('Butter'), ProductKind.butter);
    expect(ProductKind.fromName('Buttermilk'), ProductKind.bottle);
    expect(ProductKind.fromName('Buffalo Milk'), ProductKind.pouch);
    expect(ProductKind.fromName('Toned Milk'), ProductKind.bottle);
  });

  testWidgets('OptionCard shows title, subtitle, ribbon and reacts to taps', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: OptionCard(
              icon: Icons.sync_alt,
              title: 'Alternate days',
              subtitle: 'Every other day',
              selected: true,
              trailing: OptionTrailing.radio,
              ribbon: '+₹100 bonus',
              onTap: () => taps++,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Alternate days'), findsOneWidget);
    expect(find.text('Every other day'), findsOneWidget);
    expect(find.text('+₹100 bonus'), findsOneWidget);
    await tester.tap(find.text('Alternate days'));
    expect(taps, 1);
  });

  testWidgets('ProductArt paints every kind without errors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(children: [for (final k in ProductKind.values) ProductArt(k, height: 48)]),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
