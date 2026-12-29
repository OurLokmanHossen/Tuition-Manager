import 'package:flutter/services.dart';

// Loads the app's real fonts. The test font draws every letter as a wide
// square, so it would report overflows a real phone never shows.
Future<void> loadAppFont() async {
  final dmSans = FontLoader('DM Sans');
  for (final weight in ['Regular', 'SemiBold', 'Bold', 'ExtraBold']) {
    dmSans.addFont(rootBundle.load('assets/fonts/dm_sans/DMSans-$weight.ttf'));
  }
  await dmSans.load();
  final baloo = FontLoader('Baloo 2')
    ..addFont(rootBundle.load('assets/fonts/baloo2/Baloo2-ExtraBold.ttf'));
  await baloo.load();
}
