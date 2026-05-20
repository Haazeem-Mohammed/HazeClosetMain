import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  static TextStyle heading1 = GoogleFonts.inter(
    fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textDark,
  );
  static TextStyle heading2 = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textDark,
  );
  static TextStyle heading3 = GoogleFonts.inter(
    fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark,
  );
  static TextStyle heading4 = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark,
  );
  static TextStyle body = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.normal, color: AppColors.textDark,
  );
  static TextStyle bodyLight = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.normal, color: AppColors.textLight,
  );
  static TextStyle small = GoogleFonts.inter(
    fontSize: 12, fontWeight: FontWeight.normal, color: AppColors.textLight,
  );
  static TextStyle button = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.white,
  );
  static TextStyle link = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.primary,
    decoration: TextDecoration.underline,
  );
  static TextStyle price = GoogleFonts.inter(
    fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark,
  );
  static TextStyle priceOld = GoogleFonts.inter(
    fontSize: 13, fontWeight: FontWeight.normal, color: AppColors.grey,
    decoration: TextDecoration.lineThrough,
  );
  static TextStyle whiteHeading = GoogleFonts.inter(
    fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.white,
  );
  static TextStyle whiteBody = GoogleFonts.inter(
    fontSize: 14, fontWeight: FontWeight.normal, color: AppColors.white,
  );
}
