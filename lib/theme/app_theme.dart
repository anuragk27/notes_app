import 'package:material_ui/material_ui.dart';

/// Semantic theme colors for surfaces, borders, and accents that adapt
/// between the Royal Indigo (Light) and Midnight Navy (Dark) themes.
class AppColors extends ThemeExtension<AppColors> {
  final Color searchBar;
  final Color cardBorder;
  final Color menuSurface;
  final Color mutedText;

  const AppColors({
    required this.searchBar,
    required this.cardBorder,
    required this.menuSurface,
    required this.mutedText,
  });

  static const AppColors light = AppColors(
    searchBar: Color(0xFFEAEAF5),
    cardBorder: Color(0xFFDFDFEC),
    menuSurface: Color(0xFFFFFFFF),
    mutedText: Color(0xFF5E5E7A),
  );

  static const AppColors dark = AppColors(
    searchBar: Color(0xFF1B1E3B),
    cardBorder: Color(0xFF2D315C),
    menuSurface: Color(0xFF1F2242),
    mutedText: Color(0xFFA3A8CC),
  );

  @override
  AppColors copyWith({
    Color? searchBar,
    Color? cardBorder,
    Color? menuSurface,
    Color? mutedText,
  }) {
    return AppColors(
      searchBar: searchBar ?? this.searchBar,
      cardBorder: cardBorder ?? this.cardBorder,
      menuSurface: menuSurface ?? this.menuSurface,
      mutedText: mutedText ?? this.mutedText,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      searchBar: Color.lerp(searchBar, other.searchBar, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      menuSurface: Color.lerp(menuSurface, other.menuSurface, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
    );
  }
}

/// Centralized Royal Indigo (Light) & Midnight Navy (Dark) theme definitions.
class AppTheme {
  AppTheme._();

  // Light Mode palette
  static const Color _lightPrimary = Color(0xFF4F46E5);
  static const Color _lightPrimaryContainer = Color(0xFFE8E7FC);
  static const Color _lightCanvas = Color(0xFFF4F4FA);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightOnSurface = Color(0xFF18182B);
  static const Color _lightOnSurfaceVariant = Color(0xFF5E5E7A);
  static const Color _lightError = Color(0xFFDC2626);

  // Dark Mode palette
  static const Color _darkPrimary = Color(0xFF818CF8);
  static const Color _darkOnPrimary = Color(0xFF0F1020);
  static const Color _darkPrimaryContainer = Color(0xFF23264D);
  static const Color _darkOnPrimaryContainer = Color(0xFFC7D2FE);
  static const Color _darkCanvas = Color(0xFF0F1020);
  static const Color _darkSurface = Color(0xFF171932);
  static const Color _darkOnSurface = Color(0xFFEEF0FF);
  static const Color _darkOnSurfaceVariant = Color(0xFFA3A8CC);
  static const Color _darkError = Color(0xFFF87171);

  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: _lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: _lightPrimaryContainer,
      onPrimaryContainer: _lightPrimary,
      secondary: _lightPrimary,
      onSecondary: Colors.white,
      secondaryContainer: _lightPrimaryContainer,
      onSecondaryContainer: _lightPrimary,
      error: _lightError,
      onError: Colors.white,
      surface: _lightSurface,
      onSurface: _lightOnSurface,
      onSurfaceVariant: _lightOnSurfaceVariant,
      outline: Color(0xFFDFDFEC),
      outlineVariant: Color(0xFFE8E8F4),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _lightCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _lightCanvas,
        foregroundColor: _lightOnSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: _lightSurface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _lightPrimary,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _lightOnSurface,
        contentTextStyle: const TextStyle(color: Colors.white),
        actionTextColor: _darkPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: const [AppColors.light],
    );
  }

  static ThemeData get dark {
    const colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: _darkPrimary,
      onPrimary: _darkOnPrimary,
      primaryContainer: _darkPrimaryContainer,
      onPrimaryContainer: _darkOnPrimaryContainer,
      secondary: _darkPrimary,
      onSecondary: _darkOnPrimary,
      secondaryContainer: _darkPrimaryContainer,
      onSecondaryContainer: _darkOnPrimaryContainer,
      error: _darkError,
      onError: _darkCanvas,
      surface: _darkSurface,
      onSurface: _darkOnSurface,
      onSurfaceVariant: _darkOnSurfaceVariant,
      outline: Color(0xFF2D315C),
      outlineVariant: Color(0xFF23264D),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _darkCanvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkCanvas,
        foregroundColor: _darkOnSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      drawerTheme: const DrawerThemeData(
        backgroundColor: _darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: _darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: _darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: _darkPrimary,
        foregroundColor: _darkOnPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: _darkSurface,
        contentTextStyle: const TextStyle(color: _darkOnSurface),
        actionTextColor: _darkPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      extensions: const [AppColors.dark],
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
