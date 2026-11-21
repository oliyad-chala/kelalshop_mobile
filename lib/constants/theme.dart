import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // ── 1. Brand Tokens & Color Palette (Amber / Warm Gold) ──
  static const Color primary500 = Color(0xFFF59E0B); // Buttons, highlights, active icons
  static const Color primary600 = Color(0xFFD97706); // Pressed states, price emphasis
  static const Color primary50  = Color(0xFFFFFBEB); // Badges, tag backgrounds, soft cards
  static const Color primary100 = Color(0xFFFEF3C7); // Light badge fill
  static const Color primary200 = Color(0xFFFDE68A); // Border for badges

  // ── 2. Dark Navy (Text & Elevation) ──
  static const Color navy950 = Color(0xFF0F1221); // Headings, primary product titles
  static const Color navy900 = Color(0xFF1A1F36); // Body text, modal titles, headers
  static const Color navy800 = Color(0xFF252C5E); // Deep cards & hero gradient
  static const Color navy700 = Color(0xFF2D3470); // Active nav elements
  static const Color navy600 = Color(0xFF364086); // Secondary accents
  static const Color navy500 = Color(0xFF64748B); // Secondary text, subtitles, specs keys
  static const Color navy200 = Color(0xFFBCC4E2); // Subtle borders
  static const Color navy100 = Color(0xFFDDE1F0); // Ambient container
  static const Color navy50  = Color(0xFFF0F2F9); // Very light navy container

  // ── 3. Backgrounds & Surfaces ──
  static const Color screenCanvas = Color(0xFFF8FAFC); // Screen Canvas: Soft off-white
  static const Color cardSurface  = Color(0xFFFFFFFF); // Card Surfaces: Pure white
  static const Color cardBorder   = Color(0xFFF1F5F9); // Subtle 1px card border
  static const Color background   = Color(0xFFF8FAFC); // Scaffold background alias

  // ── 4. Status Badges & Semantic ──
  static const Color verifiedEmerald   = Color(0xFF10B981); // Verified Shopper emerald badge
  static const Color verifiedEmeraldBg = Color(0xFFECFDF5);
  static const Color priceOnCallBg     = Color(0xFFFFFBEB); // bg-amber-50
  static const Color priceOnCallBorder = Color(0xFFFDE68A); // border-amber-200
  static const Color priceOnCallText   = Color(0xFF92400E); // text-amber-800

  // ── 5. Backward Compatibility Aliases ──
  static const Color amber900 = Color(0xFF78350F);
  static const Color amber800 = Color(0xFF92400E);
  static const Color amber700 = Color(0xFFB45309);
  static const Color amber600 = primary600;
  static const Color amber500 = primary500;
  static const Color amber400 = Color(0xFFFBBF24);
  static const Color amber100 = primary100;
  static const Color amber50  = primary50;

  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate700 = Color(0xFF334155);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate500 = navy500;
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate100 = cardBorder;
  static const Color slate50  = screenCanvas;

  static const Color successGreen   = verifiedEmerald;
  static const Color successGreenBg = verifiedEmeraldBg;
  static const Color errorRed       = Color(0xFFEF4444);
  static const Color errorRedBg     = Color(0xFFFEF2F2);
  static const Color infoBlue       = Color(0xFF3B82F6);
  static const Color infoBlueBg     = Color(0xFFEFF6FF);
  static const Color indigoShipped  = Color(0xFF6366F1);
  static const Color indigoShippedBg = Color(0xFFEEF2FF);
  static const Color acceptedBlue   = Color(0xFF3B82F6);

  // Shadows
  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 10, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> glowAmber = [
    BoxShadow(color: Color(0x33F59E0B), blurRadius: 16, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> floatingNavShadow = [
    BoxShadow(color: Color(0x0F0F1221), blurRadius: 16, offset: Offset(0, -4)),
  ];
}

// Retaining KelalColors for backward-compatible widgets
class KelalColors {
  static const Color primaryNavy = AppColors.navy900;
  static const Color primaryNavyDark = AppColors.navy950;
  static const Color accentAmber = AppColors.primary500;
  static const Color accentAmberLight = AppColors.amber400;
  static const Color accentAmberDark = AppColors.primary600;
  static const Color softAmberBg = AppColors.primary50;
  static const Color softAmberText = AppColors.amber800;

  static const Color background = AppColors.screenCanvas;
  static const Color surface = AppColors.cardSurface;
  static const Color cardBorder = AppColors.cardBorder;
  static const Color divider = AppColors.slate200;

  static const Color textPrimary = AppColors.navy950;
  static const Color textMuted = AppColors.navy500;
  static const Color textLight = AppColors.slate400;

  static const Color verifiedGreen = AppColors.verifiedEmerald;
  static const Color verifiedGreenBg = AppColors.verifiedEmeraldBg;
  static const Color discountRed = AppColors.errorRed;
  static const Color discountRedBg = AppColors.errorRedBg;
  static const Color blueAccepted = AppColors.infoBlue;

  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.primary50,
      AppColors.primary100,
    ],
  );

  static const LinearGradient navyGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      AppColors.navy950,
      AppColors.navy900,
    ],
  );
}

class KelalTheme {
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.interTextTheme();

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.screenCanvas,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary500,
        secondary: AppColors.primary600,
        surface: AppColors.cardSurface,
        error: AppColors.errorRed,
      ),
      textTheme: baseTextTheme.copyWith(
        displayLarge: baseTextTheme.displayLarge?.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: AppColors.navy950,
          letterSpacing: -0.5,
        ),
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.navy950,
          letterSpacing: -0.3,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.navy950,
          letterSpacing: -0.2,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.navy950,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.navy900,
        ),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.navy500,
        ),
        bodySmall: baseTextTheme.bodySmall?.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.navy500,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: AppColors.navy950),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary500,
          foregroundColor: AppColors.navy950,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
