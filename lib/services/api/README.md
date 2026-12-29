# Own backend (later)

Right now the app uses Firebase. All Firebase code is in
`lib/services/firebase/firebase_backend.dart`. Screens never touch it.

To switch to your own server (for example Node.js):

1. Create `lib/services/api/api_backend.dart` with two classes:
   - `ApiAuthService implements AuthService` (login, sign up, reset ...;
     keep the JWT from the server on the phone)
   - `ApiScheduleStore implements ScheduleStore` (students and their
     classes: taught, notes, moved days, new class time)
   The interfaces are in `lib/services/auth/auth_service.dart` and
   `lib/services/store/schedule_store.dart`. Throw `AuthException` with a
   friendly message on errors.
   The screens expect links in emails: a password reset link and a
   confirm-your-email link (`sendEmailVerification`, `checkEmailVerified`).
2. In `lib/app_services.dart`, replace the Firebase lines in
   `setupServices()` with your classes.
3. Delete `lib/services/firebase/`, the firebase packages in `pubspec.yaml`,
   `firebase.json`, `firestore.rules`, `android/app/google-services.json`,
   `ios/Runner/GoogleService-Info.plist` and the FlutterFire lines in
   `android/settings.gradle.kts` and `android/app/build.gradle.kts`.
4. Move the users' data from Firestore to your database (users/{uid} and
   users/{uid}/students and users/{uid}/classes).
