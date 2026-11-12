import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

const productSearchBackground = Color(0xFFF7F9F8);
const productSearchMuted = Color(0xFF788685);
const productSearchBorder = Color(0xFFE9EFED);
const productSearchSoftGreen = Color(0xFFEAF8F1);
const productSearchSoftGreenBorder = Color(0xFFD6EFE3);

const productCardRadius = 17.0;
const productCardVitrineRadius = 12.0;

/// Display tipography for brand moments only (e.g. "eTem!").
const brandDisplay = TextStyle(
  color: AppColors.darkPetrol,
  fontSize: 29,
  height: 1.1,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.4,
);

const brandDisplayAccent = TextStyle(
  color: AppColors.primaryGreen,
  fontSize: 29,
  height: 1.1,
  fontWeight: FontWeight.w800,
  letterSpacing: -0.4,
);

BoxDecoration productCardDecoration({Color? borderColor}) {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(productCardRadius),
    border: Border.all(color: borderColor ?? productSearchBorder),
    boxShadow: const [
      BoxShadow(
        color: Color(0x07173738),
        blurRadius: 12,
        offset: Offset(0, 4),
      ),
    ],
  );
}

BoxDecoration proximityChipDecoration = BoxDecoration(
  color: productSearchSoftGreen,
  borderRadius: BorderRadius.circular(8),
  border: Border.all(color: productSearchSoftGreenBorder),
);

BoxDecoration storeChipDecoration = BoxDecoration(
  color: const Color(0xFFF4F8F6),
  borderRadius: BorderRadius.circular(8),
);
