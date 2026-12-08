import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

void main() {
  test('paise format as rupees with Indian grouping', () {
    expect(formatPaise(6000), '₹60.00');
    expect(formatPaise(140000), '₹1,400.00');
    expect(formatPaise(14000000), '₹1,40,000.00');
    expect(formatPaise(5), '₹0.05');
  });

  test('short format drops .00 only for whole rupees', () {
    expect(formatPaiseShort(200000), '₹2,000');
    expect(formatPaiseShort(6050), '₹60.50');
  });

  test('rupee chips to paise', () => expect(rupeesToPaise(500), 50000));
}
