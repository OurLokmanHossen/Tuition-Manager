// A login error with a message that is safe to show to the user.
class AuthException implements Exception {
  const AuthException(this.message, {this.isCanceled = false});

  final String message;

  // True when the user closed the login popup. Screens should stay quiet.
  final bool isCanceled;

  @override
  String toString() => message;
}
