import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Seed color — teal/cyan
  static const Color seedColor = Color(0xFF00897B);
  static const Color habitGreen = Color(0xFF43A047);
  static const Color errorRed = Color(0xFFE53935);
  static const Color warningAmber = Color(0xFFFFA000);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );
    return _build(colorScheme);
  }

  static ThemeData dark() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );
    return _build(colorScheme);
  }

  static ThemeData _build(ColorScheme colorScheme) {
    final textTheme = GoogleFonts.nunitoTextTheme().copyWith(
      displayLarge: GoogleFonts.nunito(
          fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineMedium:
          GoogleFonts.nunito(fontWeight: FontWeight.w700),
      titleLarge:
          GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 18),
      titleMedium:
          GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 16),
      titleSmall:
          GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
      bodyLarge: GoogleFonts.nunito(fontWeight: FontWeight.w500),
      bodyMedium: GoogleFonts.nunito(fontWeight: FontWeight.w400),
      labelLarge:
          GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: false,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: GoogleFonts.nunito(
          fontWeight: FontWeight.w700,
          fontSize: 20,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withOpacity(0.5),
          ),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.all(
          GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: colorScheme.outlineVariant.withOpacity(0.4),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),
    );
  }

  /// Priority colors
  static Color priorityColor(int priority, ColorScheme cs) {
    switch (priority) {
      case 0:
        return cs.secondary;
      case 2:
        return errorRed;
      default:
        return warningAmber;
    }
  }

  /// Habit/task preset colors (for color picker)
  static const List<Color> presetColors = [
    Color(0xFF00897B), // teal (primary)
    Color(0xFF00ACC1), // cyan
    Color(0xFF26C6DA), // light cyan
    Color(0xFF43A047), // green
    Color(0xFF039BE5), // blue
    Color(0xFF5C6BC0), // indigo
    Color(0xFF8E24AA), // purple
    Color(0xFFE91E63), // pink
    Color(0xFFE53935), // red
    Color(0xFFFFA000), // amber
    Color(0xFFFF7043), // deep orange
    Color(0xFF546E7A), // blue grey
  ];
}
