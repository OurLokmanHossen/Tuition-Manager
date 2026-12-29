const minPasswordLength = 8;

bool isValidEmail(String email) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

// Spaces, dashes and a leading + are allowed: "01712-345678".
bool isValidPhone(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  return digits.length >= 10 && digits.length <= 15;
}

bool hasNumber(String text) => text.contains(RegExp(r'[0-9]'));

bool isStrongPassword(String password) =>
    password.length >= minPasswordLength && hasNumber(password);

// 0–4: one point each for length, a number, upper + lower case, and a
// symbol or 12+ characters. Fills the bars under the password field.
int passwordScore(String password) => [
  password.length >= minPasswordLength,
  hasNumber(password),
  password.contains(RegExp('[A-Z]')) && password.contains(RegExp('[a-z]')),
  password.length >= 12 || password.contains(RegExp(r'[^A-Za-z0-9]')),
].where((ok) => ok).length;
