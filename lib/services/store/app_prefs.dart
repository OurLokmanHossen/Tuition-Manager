import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The Settings switches (S27). Kept on this phone. Screens listen to them.
final hapticFeedback = ValueNotifier(true);
final mascotAnimations = ValueNotifier(true);
final showAmounts = ValueNotifier(false);

// Reads the saved switches once at start, then saves every change.
Future<void> loadPrefs() async {
  final prefs = await SharedPreferences.getInstance();
  final switches = {
    'hapticFeedback': hapticFeedback,
    'mascotAnimations': mascotAnimations,
    'showAmounts': showAmounts,
  };
  switches.forEach((key, notifier) {
    notifier.value = prefs.getBool(key) ?? notifier.value;
    notifier.addListener(() => prefs.setBool(key, notifier.value));
  });
}

// A light tap feel, when the Haptic feedback switch is on.
void tapFeedback() {
  if (hapticFeedback.value) HapticFeedback.selectionClick();
}
