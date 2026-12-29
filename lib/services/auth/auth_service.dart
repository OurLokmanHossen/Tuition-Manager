import 'app_user.dart';

// Everything the app needs from a login backend. Screens only use this.
// Errors are thrown as AuthException with a message safe to show.
abstract class AuthService {
  // Emits the current user right away, then again after every sign in / out.
  Stream<AppUser?> authStateChanges();

  AppUser? get currentUser;

  Future<AppUser> signIn(String email, String password);

  // Also emails a link to confirm the address.
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<AppUser> signInWithGoogle();

  // Emails a link that lets the user set a new password.
  Future<void> sendPasswordReset(String email);

  // Sends the confirm-your-email link again.
  Future<void> sendEmailVerification();

  // Asks the backend again: true once the user tapped the link.
  Future<bool> checkEmailVerified();

  // The tutor name shown in the app.
  Future<void> updateName(String name);

  // Deletes the sign-in account and all the user's data.
  Future<void> deleteAccount();

  Future<void> signOut();
}
