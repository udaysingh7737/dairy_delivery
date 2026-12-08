import 'package:admin_panel/core/money_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rupees typed by the admin become integer paise', () {
    expect(parseRupeesToPaise('60'), 6000);
    expect(parseRupeesToPaise('60.5'), 6050);
    expect(parseRupeesToPaise('60.05'), 6005);
    expect(parseRupeesToPaise('1,200.00'), 120000);
    expect(parseRupeesToPaise('₹0.29'), 29); // a double would give 28
    expect(parseRupeesToPaise(' 2000 '), 200000);
  });

  test('anything that is not a plain amount is rejected', () {
    for (final bad in ['', 'abc', '-5', '1.234', '1.', '.5', '1e3', '1 2']) {
      expect(parseRupeesToPaise(bad), isNull, reason: bad);
    }
  });

  test('paise → text for editing', () {
    expect(paiseToRupeesInput(6000), '60');
    expect(paiseToRupeesInput(6050), '60.50');
    expect(paiseToRupeesInput(6005), '60.05');
  });
}
