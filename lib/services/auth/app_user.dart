// The logged-in user, in our own shape (no backend types).
class AppUser {
  const AppUser({
    required this.id,
    this.name,
    this.email,
    this.photoUrl,
    this.emailVerified = true,
    this.google = false,
    this.joined,
  });

  final String id;
  final String? name;
  final String? email;
  final String? photoUrl;

  // False after an email sign up until the user taps the link in the email.
  final bool emailVerified;

  final bool google; // signed in with a Google account
  final DateTime? joined; // when the account was made
}
