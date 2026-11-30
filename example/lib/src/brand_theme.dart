import 'package:flutter/material.dart';

/// Boffin Coders gold, shared with the documentation website.
const Color brandGold = Color(0xFFD4A012);

/// A darker gold for text and outlines on light backgrounds, so it stays
/// readable on white.
const Color brandGoldDark = Color(0xFF8A6500);

/// Boffin Coders near-black.
const Color brandBlack = Color(0xFF0D0D0D);

/// The showcase theme: gold on white in light mode, gold on near-black in
/// dark mode, matching the documentation website.
ThemeData brandTheme(Brightness brightness) {
  final bool dark = brightness == Brightness.dark;
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: brandGold,
    brightness: brightness,
    // Keeps the generated colors close to the brand gold instead of the
    // muted tones of the default tonal-spot scheme.
    dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
  ).copyWith(
    primary: dark ? brandGold : brandGoldDark,
    onPrimary: dark ? brandBlack : Colors.white,
    surface: dark ? brandBlack : Colors.white,
  );
  return ThemeData(colorScheme: scheme);
}
