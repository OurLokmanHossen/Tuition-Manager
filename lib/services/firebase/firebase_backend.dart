// ALL Firebase code of the app is in this file (firebase_options.dart next
// to it is only generated config). No screen imports Firebase.
//
// Moving to your own backend later: write the same three classes for your
// server (see lib/services/api/README.md) and switch them in
// lib/app_services.dart. Then delete this folder.
//
// Firestore layout (only the owner can read or write, see firestore.rules):
//   users/{uid}                 name, email, profile
//   users/{uid}/students/{id}   name, fee, target, guardianPhone, days, time,
//                               since, createdAt, oldDays (see Student)
//   users/{uid}/classes/{studentId_date}  studentId, date, movedTo, done,
//                               missed, note, time (see ClassRecord)
//   users/{uid}/payments/{studentId_month}  studentId, month, amount, paidOn

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../auth/app_user.dart';
import '../auth/auth_exception.dart';
import '../auth/auth_service.dart';
import '../store/schedule_store.dart';
import 'firebase_options.dart';

FirebaseAuth get _auth => FirebaseAuth.instance;

DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
    FirebaseFirestore.instance.collection('users').doc(uid);

class FirebaseAuthService implements AuthService {
  FirebaseAuthService._();

  // Starts Firebase. Called once from setupServices().
  static Future<FirebaseAuthService> create() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await GoogleSignIn.instance.initialize();
    return FirebaseAuthService._();
  }

  // userChanges (not authStateChanges) also fires after sign up sets the name.
  @override
  Stream<AppUser?> authStateChanges() => _auth.userChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Future<AppUser> signIn(String email, String password) => _run(() async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _toAppUser(result.user)!;
  });

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String password,
  }) => _run(() async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = result.user!;
    await user.updateDisplayName(name.trim());
    await _userDoc(user.uid).set({
      'name': name.trim(),
      'email': user.email,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await user.sendEmailVerification();
    return AppUser(
      id: user.uid,
      name: name.trim(),
      email: user.email,
      emailVerified: false,
    );
  });

  @override
  Future<AppUser> signInWithGoogle() => _run(() async {
    final account = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    return _toAppUser(result.user)!;
  });

  @override
  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> sendEmailVerification() => _run(() async {
    await _auth.currentUser?.sendEmailVerification();
  });

  // reload() fetches the latest "verified" flag from Firebase.
  @override
  Future<bool> checkEmailVerified() => _run(() async {
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  });

  @override
  Future<void> updateName(String name) => _run(() async {
    final user = _auth.currentUser!;
    await user.updateDisplayName(name.trim());
    await _userDoc(
      user.uid,
    ).set({'name': name.trim()}, SetOptions(merge: true));
  });

  // Firebase only deletes an account shortly after a login, so check that
  // first: otherwise the data would be gone but the account would stay.
  @override
  Future<void> deleteAccount() => _run(() async {
    final user = _auth.currentUser!;
    final lastLogin = user.metadata.lastSignInTime;
    if (lastLogin == null ||
        DateTime.now().difference(lastLogin) > const Duration(minutes: 4)) {
      throw const AuthException(
        'For your safety, log out and log in again, then delete the account.',
      );
    }
    await _commitInChunks(await _userDataDeletes(user.uid));
    await _userDoc(user.uid).delete();
    await user.delete();
    await GoogleSignIn.instance.signOut();
  });

  @override
  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
  }

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      name: user.displayName,
      email: user.email,
      photoUrl: user.photoURL,
      emailVerified: user.emailVerified,
      google: user.providerData.any((p) => p.providerId == 'google.com'),
      joined: user.metadata.creationTime?.toLocal(),
    );
  }
}

class FirebaseScheduleStore implements ScheduleStore {
  CollectionReference<Map<String, dynamic>> _classes(String userId) =>
      _userDoc(userId).collection('classes');

  // Kept in the user's profile.
  @override
  Stream<List<String>> subjects(String userId) =>
      _userDoc(userId).snapshots().map((user) {
        final profile = user.data()?['profile'] as Map?;
        return List<String>.from(profile?['subjects'] as List? ?? const []);
      });

  @override
  Future<void> addSubject(String userId, String subject) => _run(
    () => _userDoc(userId).set({
      'profile': {
        'subjects': FieldValue.arrayUnion([subject]),
      },
    }, SetOptions(merge: true)),
  );

  @override
  Future<void> removeSubject(String userId, String subject) => _run(
    () => _userDoc(userId).set({
      'profile': {
        'subjects': FieldValue.arrayRemove([subject]),
      },
    }, SetOptions(merge: true)),
  );

  @override
  Stream<List<Student>> students(String userId) => _userDoc(userId)
      .collection('students')
      .snapshots()
      .map((s) => [for (final d in s.docs) Student.fromMap(d.id, d.data())]);

  @override
  Stream<List<ClassRecord>> classes(String userId, {required DateTime since}) =>
      _classes(userId)
          .where('date', isGreaterThanOrEqualTo: dayKey(since))
          .snapshots()
          .map((s) => [for (final d in s.docs) ClassRecord.fromMap(d.data())]);

  @override
  Future<void> saveClass(String userId, ClassRecord record) =>
      _run(() => _classes(userId).doc(record.id).set(record.toMap()));

  @override
  Future<void> addStudent(String userId, Map<String, dynamic> student) => _run(
    () => _userDoc(userId).collection('students').add({
      ...student,
      // The Students list shows them in the order they were added.
      'createdAt': DateTime.now().toIso8601String(),
    }),
  );

  @override
  Future<void> updateStudent(
    String userId,
    String studentId,
    Map<String, dynamic> fields,
  ) => _run(
    () => _userDoc(userId).collection('students').doc(studentId).update(fields),
  );

  @override
  Future<void> deleteStudent(String userId, String studentId) => _run(() async {
    final classes = await _classes(
      userId,
    ).where('studentId', isEqualTo: studentId).get();
    // One batch: the student and classes go together or not at all.
    // shortcut: a batch holds 500 writes, fine for years of one student.
    final batch = FirebaseFirestore.instance.batch()
      ..delete(_userDoc(userId).collection('students').doc(studentId));
    for (final doc in classes.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  });

  CollectionReference<Map<String, dynamic>> _payments(String userId) =>
      _userDoc(userId).collection('payments');

  @override
  Stream<List<Payment>> payments(String userId) => _payments(
    userId,
  ).snapshots().map((s) => [for (final d in s.docs) Payment.fromMap(d.data())]);

  @override
  Future<void> savePayment(String userId, Payment payment) =>
      _run(() => _payments(userId).doc(payment.id).set(payment.toMap()));

  @override
  Future<void> deletePayment(String userId, String paymentId) =>
      _run(() => _payments(userId).doc(paymentId).delete());

  @override
  Future<Map<String, List<Map<String, dynamic>>>> studentData(
    String userId,
    String studentId,
  ) => _run(() async {
    final student = await _userDoc(
      userId,
    ).collection('students').doc(studentId).get();
    final classes = await _classes(
      userId,
    ).where('studentId', isEqualTo: studentId).get();
    return {
      'students': [
        if (student.exists) {...student.data()!, 'id': student.id},
      ],
      'classes': [
        for (final d in classes.docs) {...d.data(), 'id': d.id},
      ],
    };
  });

  @override
  Future<void> restoreData(
    String userId,
    Map<String, List<Map<String, dynamic>>> data,
  ) => _run(() => _commitInChunks(_setWrites(userId, data)));
}

// Writes that save each item of [data] under its own 'id'.
List<void Function(WriteBatch)> _setWrites(
  String userId,
  Map<String, List<Map<String, dynamic>>> data,
) => [
  for (final name in dataCollections)
    for (final item in data[name] ?? const <Map<String, dynamic>>[])
      (batch) => batch.set(
        _userDoc(userId).collection(name).doc(item['id'] as String),
        {...item}..remove('id'),
      ),
];

// The deletes for the user's students, classes and payments
// (not users/{uid}). Offline, get() reads the phone's copy.
Future<List<void Function(WriteBatch)>> _userDataDeletes(String userId) async {
  final deletes = <void Function(WriteBatch)>[];
  for (final name in dataCollections) {
    final docs = await _userDoc(userId).collection(name).get();
    for (final doc in docs.docs) {
      deletes.add((batch) => batch.delete(doc.reference));
    }
  }
  return deletes;
}

// A batch holds at most 500 writes, so big jobs go in several batches.
// All batches are started before waiting: offline they wait in the
// phone's queue, in order, and reach the server when back online.
// shortcut: not all-or-nothing past 450 writes; fine for Delete Account and a student Undo.
Future<void> _commitInChunks(List<void Function(WriteBatch)> writes) async {
  const chunk = 450;
  final commits = <Future<void>>[];
  for (var i = 0; i < writes.length; i += chunk) {
    final batch = FirebaseFirestore.instance.batch();
    for (final write in writes.skip(i).take(chunk)) {
      write(batch);
    }
    commits.add(batch.commit());
  }
  await Future.wait(commits);
}

// Turns Firebase and Google errors into AuthException, so screens never see
// Firebase types and always get a message they can show.
Future<T> _run<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on GoogleSignInException catch (e) {
    if (e.code == GoogleSignInExceptionCode.canceled) {
      throw const AuthException('Sign-in canceled', isCanceled: true);
    }
    throw AuthException(e.description ?? e.code.name);
  } on FirebaseException catch (e) {
    // FirebaseAuthException is a FirebaseException too.
    throw AuthException(_friendlyMessage(e.code));
  }
}

String _friendlyMessage(String code) {
  switch (code) {
    case 'wrong-password':
    case 'invalid-credential':
      return 'Wrong email or password. Try again.';
    case 'user-not-found':
      return 'No account found with this email.';
    case 'email-already-in-use':
      return 'An account with this email already exists.';
    case 'invalid-email':
      return 'This email address is not valid.';
    case 'weak-password':
      return 'Use at least 8 characters with a number.';
    case 'network-request-failed':
    case 'unavailable':
      return 'No internet connection. Please try again.';
    case 'too-many-requests':
      return 'Too many tries. Please wait a little and try again.';
    case 'requires-recent-login':
      return 'For your safety, log out and log in again, then try again.';
    case 'permission-denied':
      return 'Not allowed to save. Please log in again.';
    default:
      return 'Something went wrong ($code). Please try again.';
  }
}
