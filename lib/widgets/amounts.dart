import 'package:flutter/services.dart';

// "3,000" -> 3000. Null when empty or not a number.
int? parseAmount(String text) => int.tryParse(text.replaceAll(',', ''));

String withCommas(int amount) => amount.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

// Keeps only digits and adds commas while typing: 3000 -> 3,000.
// shortcut: the cursor always jumps to the end, fine for short amounts.
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return TextEditingValue.empty;
    final amount = int.tryParse(digits);
    if (amount == null) return oldValue; // too big for an int
    final text = withCommas(amount);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
