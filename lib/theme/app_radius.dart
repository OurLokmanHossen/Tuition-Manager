import 'package:flutter/painting.dart';

// The only corner sizes in the app. Tiny bars and pictures have their own.
class AppRadius {
  static const small = BorderRadius.all(Radius.circular(12)); // days, tiles
  static const button = BorderRadius.all(Radius.circular(16)); // and fields
  static const card = BorderRadius.all(Radius.circular(20));
  static const sheet = BorderRadius.all(Radius.circular(28)); // and dialogs
}
