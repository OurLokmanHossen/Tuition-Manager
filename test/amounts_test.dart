import 'package:flutter_test/flutter_test.dart';
import 'package:tuition_manager/widgets/amounts.dart';

void main() {
  test('amounts get commas and parse back', () {
    expect(withCommas(0), '0');
    expect(withCommas(999), '999');
    expect(withCommas(3000), '3,000');
    expect(withCommas(1234567), '1,234,567');
    expect(parseAmount('3,000'), 3000);
    expect(parseAmount(''), isNull);
  });

  test('fee formatter keeps digits only and adds commas', () {
    final formatter = ThousandsFormatter();
    TextEditingValue type(String text) => formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(text: text),
    );
    expect(type('3000').text, '3,000');
    expect(type('3,0a00').text, '3,000');
    expect(type('abc').text, '');
  });
}
