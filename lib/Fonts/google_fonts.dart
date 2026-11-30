import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTextStyles {
  static const Color accentColor = Color(0xFF007AFF);

  static TextStyle logoStyle({required Color color, double size = 25}) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: color,
      letterSpacing: -0.8,
    );
  }

  static TextStyle heading({required Color color, double size = 24}) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: FontWeight.w900,
      color: color,
      letterSpacing: -0.5,
    );
  }

  static TextStyle subTitle({required Color color, double size = 13}) {
    return GoogleFonts.spaceGrotesk(
      fontSize: size,
      fontWeight: FontWeight.w500,
      color: color,
      height: 1.5,
    );
  }
}