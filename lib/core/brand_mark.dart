import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:emanga_app/core/app_theme.dart';

/// Refined Flip·Leaf brand wordmark and hand-illustrated emblem.
class FlipLeafBrand extends StatelessWidget {
  const FlipLeafBrand({
    super.key,
    this.fontSize = 22,
    this.showEmblem = true,
    this.emblemSize = 28,
    this.centered = false,
  });

  final double fontSize;
  final bool showEmblem;
  final double emblemSize;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final wordmark = RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: 'Flip',
            style: GoogleFonts.outfit(
              color: AppColors.textPrimary,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          TextSpan(
            text: '·',
            style: GoogleFonts.outfit(
              color: AppColors.accent,
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
            ),
          ),
          TextSpan(
            text: 'Leaf',
            style: GoogleFonts.outfit(
              color: AppColors.accent,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );

    if (!showEmblem) return wordmark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        FlipLeafEmblem(size: emblemSize, borderRadius: emblemSize * 0.26),
        SizedBox(width: emblemSize * 0.36),
        wordmark,
      ],
    );
  }
}

class FlipLeafEmblem extends StatelessWidget {
  const FlipLeafEmblem({
    super.key,
    this.size = 48,
    this.borderRadius = 12,
  });

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.asset(
          'lib/assets/Images/flipleaf_icon.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'lib/assets/Images/flipleaf.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: AppColors.accentMuted,
              alignment: Alignment.center,
              child: Icon(
                Icons.eco_rounded,
                color: AppColors.accent,
                size: size * 0.56,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
