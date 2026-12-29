# Tuition Manager

An Android app that helps private tutors manage class schedules, attendance, and monthly fees in one place.

![Today, Students, Move class and Payments screens](screenshots/app.png)

## Why I built it

When I was working as a private tutor, I once counted 16 days of classes, but the student's guardian said it was 14. That is when I thought tutors need an easy way to keep their own record.

I started with counting classes, then added the other things a tutor has to keep track of. The app answers four questions:

1. Who do I teach today, and when?
2. How many classes have I taught each student this month?
3. Which classes were missed or moved?
4. Who has paid, and who still has to?

## Features

- **Today:** the day's classes sorted by time, marked as taught with one tap
- **Move a class:** pick a free day, with Undo
- **Class notes:** what was taught, by subject
- **Attendance:** a monthly calendar for each student
- **Payments:** who has paid and how much is still to come
- **Dashboard:** monthly income
- **Account:** email or Google sign-in, with each tutor's data kept private

## Product decisions

| Decision | Why |
|---|---|
| A dated attendance calendar for each student | If the count is ever questioned, the tutor can check it day by day |
| One tap to mark a class taught | It is the action a tutor repeats every day |
| Free for up to 3 students | A tutor can try every feature before paying |
| Works offline after sign-in | Tutors move between homes and may lose connection |
| Few words on each screen | The app should be clear without a guide |

The Pro page shows the planned prices. Payment is not connected yet.

## Built with

Flutter, Dart, Firebase Authentication, Cloud Firestore

I made the product decisions, set the features and scope, and tested the app. The code was built with the help of AI coding tools.

## Run it yourself

The Firebase config is not in this repository, so you need a free Firebase project of your own.

1. Install [Flutter](https://docs.flutter.dev/get-started/install) (made with 3.41.8), the [Firebase CLI](https://firebase.google.com/docs/cli) and the FlutterFire CLI:
   ```
   dart pub global activate flutterfire_cli
   ```
2. In the [Firebase console](https://console.firebase.google.com), create a project. Turn on **Authentication** (Email/Password and Google) and create a **Cloud Firestore** database.
3. Paste the contents of `firestore.rules` into the Rules tab of Firestore and publish them.
4. Connect the app to your project:
   ```
   firebase login
   flutterfire configure --out=lib/services/firebase/firebase_options.dart
   ```
5. For Google sign-in on Android, add your debug SHA-1 key to the Android app in Firebase, then run step 4 again.
6. Run the app:
   ```
   flutter pub get
   flutter run
   ```

Run the tests with `flutter test`. They use sample data, not Firebase, but the config from step 4 must exist for the code to compile.

The app has been tested on Android only. The iOS version has not been run.

## Project structure

```
lib/
  screens/    each page of the app
  services/   sign-in, data and Firebase
  theme/      colours, text styles and corner sizes
  widgets/    parts shared between pages
test/         automated tests
```
