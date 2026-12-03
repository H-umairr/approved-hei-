import 'package:approved_hai/app/config/app_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('groupDigits uses thousands separators', () {
    expect(groupDigits(0), '0');
    expect(groupDigits(999), '999');
    expect(groupDigits(1000), '1,000');
    expect(groupDigits(98674), '98,674');
    expect(groupDigits(1234567), '1,234,567');
  });

  test('formatPkr rounds and prefixes Rs', () {
    expect(formatPkr(98674), 'Rs 98,674');
    expect(formatPkr(122309.4), 'Rs 122,309');
    expect(formatPkr(5784.0), 'Rs 5,784');
    expect(formatPkr(0), 'Rs 0');
    expect(formatPkr(-500), '-Rs 500');
  });
}
