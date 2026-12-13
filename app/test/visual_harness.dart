import 'package:flutter/services.dart';

/// Use the exact shipped faces rather than the square placeholder test font.
Future<void> loadVisualFonts() async {
  for (final family in ['Inter', 'Fraunces', 'MaterialIcons']) {
    final loader = FontLoader(family);
    if (family == 'MaterialIcons') {
      loader.addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    } else {
      for (final suffix in [
        '400Regular',
        '700Bold',
        if (family == 'Fraunces') '400Regular_Italic',
      ]) {
        loader.addFont(rootBundle.load('assets/fonts/${family}_$suffix.ttf'));
      }
    }
    await loader.load();
  }
}
