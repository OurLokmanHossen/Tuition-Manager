// An AuthService for tests. Not a test file itself.
import 'package:tuition_manager/services/auth/app_user.dart';
import 'package:tuition_manager/services/auth/auth_exception.dart';
import 'package:tuition_manager/services/auth/auth_service.dart';

// Records calls, so the tests need no Firebase.
class FakeAuth implements AuthService {
  final calls = <String>[];
  bool verified = false;

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  AppUser? user; // who is logged in

  @override
  AppUser? get currentUser => user;

  @override
  Future<AppUser> signIn(String email, String password) async {
    calls.add('signIn $email');
    if (password != 'right123') {
      throw const AuthException('Wrong email or password. Try again.');
    }
    return AppUser(id: 'u1', email: email);
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    calls.add('signUp $name $email');
    return AppUser(id: 'u1', name: name, email: email, emailVerified: false);
  }

  @override
  Future<AppUser> signInWithGoogle() async => const AppUser(id: 'g1');

  @override
  Future<void> sendPasswordReset(String email) async =>
      calls.add('reset $email');

  @override
  Future<void> sendEmailVerification() async => calls.add('verifyEmail');

  @override
  Future<bool> checkEmailVerified() async => verified;

  @override
  Future<void> updateName(String name) async {
    calls.add('updateName $name');
    user = AppUser(id: user!.id, name: name, email: user!.email);
  }

  @override
  Future<void> deleteAccount() async => calls.add('deleteAccount');

  @override
  Future<void> signOut() async => calls.add('signOut');
}
