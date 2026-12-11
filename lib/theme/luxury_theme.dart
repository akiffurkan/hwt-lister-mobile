import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LuxuryColors {
  // Altın ve Lüks Vurgu Renkleri (Varsayılan Referanslar)
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFF5D77F);
  static const Color goldDark = Color(0xFFAA771C);
  static const Color goldGlow = Color(0x33D4AF37);

  // Koyu Lüks Tema Renkleri
  static const Color darkBg = Color(0xFF090B10);
  static const Color darkSurface = Color(0xFF131722);
  static const Color darkCard = Color(0xFF191F2E);
  static const Color darkBorder = Color(0x33D4AF37);

  // Açık Lüks Tema Renkleri
  static const Color lightBg = Color(0xFFF9F7F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF5F2EB);
  static const Color lightBorder = Color(0x44D4AF37);

  // Altın Gradyanlar
  static const LinearGradient goldGradient = LinearGradient(
    colors: [goldLight, gold, goldDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlowGradient = LinearGradient(
    colors: [Color(0x22D4AF37), Colors.transparent],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

enum AppThemePreset {
  luxuryDark('themeDark', Icons.dark_mode_outlined),
  luxuryLight('themeLight', Icons.light_mode_outlined),
  galaxy('themeGalaxy', Icons.auto_awesome_outlined),
  ocean('themeOcean', Icons.water_outlined),
  emerald('themeEmerald', Icons.diamond_outlined),
  ruby('themeRuby', Icons.local_fire_department_outlined),
  cyber('themeCyber', Icons.bolt_outlined),
  custom('themeCustom', Icons.palette_outlined);

  final String localeKey;
  final IconData icon;

  const AppThemePreset(this.localeKey, this.icon);
}

class AppThemePalette {
  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color card;
  final Color accent;
  final Color accentLight;
  final Color accentDark;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  const AppThemePalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.card,
    required this.accent,
    required this.accentLight,
    required this.accentDark,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
  });

  bool get isDark => brightness == Brightness.dark;
}

class ThemeController extends ChangeNotifier {
  static const String _presetKey = 'selected_theme_preset';
  static const String _customBgKey = 'custom_theme_bg';
  static const String _customCardKey = 'custom_theme_card';
  static const String _customAccentKey = 'custom_theme_accent';
  static const String _customDarkKey = 'custom_theme_is_dark';

  AppThemePreset _preset = AppThemePreset.luxuryDark;
  Color _customBg = const Color(0xFF0D0F18);
  Color _customCard = const Color(0xFF1A1F33);
  Color _customAccent = const Color(0xFF38BDF8);
  bool _customIsDark = true;

  AppThemePreset get preset => _preset;
  Color get customBg => _customBg;
  Color get customCard => _customCard;
  Color get customAccent => _customAccent;
  bool get customIsDark => _customIsDark;

  ThemeController() {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final presetName = prefs.getString(_presetKey);
      if (presetName != null) {
        _preset = AppThemePreset.values.firstWhere(
          (p) => p.name == presetName,
          orElse: () => AppThemePreset.luxuryDark,
        );
      }
      final bgVal = prefs.getInt(_customBgKey);
      final cardVal = prefs.getInt(_customCardKey);
      final accentVal = prefs.getInt(_customAccentKey);
      final isDarkVal = prefs.getBool(_customDarkKey);

      if (bgVal != null) _customBg = Color(bgVal);
      if (cardVal != null) _customCard = Color(cardVal);
      if (accentVal != null) _customAccent = Color(accentVal);
      if (isDarkVal != null) _customIsDark = isDarkVal;

      notifyListeners();
    } catch (_) {}
  }

  Future<void> setPreset(AppThemePreset preset) async {
    _preset = preset;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_presetKey, preset.name);
    } catch (_) {}
  }

  Future<void> updateCustomTheme({
    Color? bg,
    Color? card,
    Color? accent,
    bool? isDark,
  }) async {
    if (bg != null) _customBg = bg;
    if (card != null) _customCard = card;
    if (accent != null) _customAccent = accent;
    if (isDark != null) _customIsDark = isDark;
    _preset = AppThemePreset.custom;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_presetKey, AppThemePreset.custom.name);
      await prefs.setInt(_customBgKey, _customBg.toARGB32());
      await prefs.setInt(_customCardKey, _customCard.toARGB32());
      await prefs.setInt(_customAccentKey, _customAccent.toARGB32());
      await prefs.setBool(_customDarkKey, _customIsDark);
    } catch (_) {}
  }

  AppThemePalette get palette => paletteFor(_preset);

  AppThemePalette paletteFor(AppThemePreset targetPreset) {
    switch (targetPreset) {
      case AppThemePreset.luxuryDark:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: LuxuryColors.darkBg,
          surface: LuxuryColors.darkSurface,
          card: LuxuryColors.darkCard,
          accent: LuxuryColors.gold,
          accentLight: LuxuryColors.goldLight,
          accentDark: LuxuryColors.goldDark,
          border: LuxuryColors.darkBorder,
          textPrimary: Colors.white,
          textSecondary: Color(0xFFC0C7D5),
        );
      case AppThemePreset.luxuryLight:
        return const AppThemePalette(
          brightness: Brightness.light,
          bg: LuxuryColors.lightBg,
          surface: LuxuryColors.lightSurface,
          card: LuxuryColors.lightCard,
          accent: LuxuryColors.goldDark,
          accentLight: LuxuryColors.gold,
          accentDark: LuxuryColors.goldDark,
          border: LuxuryColors.lightBorder,
          textPrimary: Colors.black87,
          textSecondary: Colors.black54,
        );
      case AppThemePreset.galaxy:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: Color(0xFF0A0618),
          surface: Color(0xFF130B29),
          card: Color(0xFF1D123D),
          accent: Color(0xFFC084FC),
          accentLight: Color(0xFFE9D5FF),
          accentDark: Color(0xFF9333EA),
          border: Color(0x44C084FC),
          textPrimary: Colors.white,
          textSecondary: Color(0xFFD8CCEE),
        );
      case AppThemePreset.ocean:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: Color(0xFF06131F),
          surface: Color(0xFF0C1F31),
          card: Color(0xFF122C44),
          accent: Color(0xFF2DD4BF),
          accentLight: Color(0xFF99F6E4),
          accentDark: Color(0xFF0D9488),
          border: Color(0x442DD4BF),
          textPrimary: Colors.white,
          textSecondary: Color(0xFFBAE6FD),
        );
      case AppThemePreset.emerald:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: Color(0xFF05140E),
          surface: Color(0xFF0B241A),
          card: Color(0xFF113325),
          accent: Color(0xFF34D399),
          accentLight: Color(0xFFA7F3D0),
          accentDark: Color(0xFF059669),
          border: Color(0x4434D399),
          textPrimary: Colors.white,
          textSecondary: Color(0xFFC6F6D5),
        );
      case AppThemePreset.ruby:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: Color(0xFF17070B),
          surface: Color(0xFF260D14),
          card: Color(0xFF36141E),
          accent: Color(0xFFFB7185),
          accentLight: Color(0xFFFECDD3),
          accentDark: Color(0xFFE11D48),
          border: Color(0x44FB7185),
          textPrimary: Colors.white,
          textSecondary: Color(0xFFFBCFE8),
        );
      case AppThemePreset.cyber:
        return const AppThemePalette(
          brightness: Brightness.dark,
          bg: Color(0xFF05050A),
          surface: Color(0xFF0E0E1A),
          card: Color(0xFF16162A),
          accent: Color(0xFF00F5D4),
          accentLight: Color(0xFF80FFEA),
          accentDark: Color(0xFF00BBF9),
          border: Color(0x5500F5D4),
          textPrimary: Colors.white,
          textSecondary: Color(0xFFCBD5E1),
        );
      case AppThemePreset.custom:
        final hsl = HSLColor.fromColor(_customAccent);
        final lightAcc = hsl.withLightness((hsl.lightness + 0.16).clamp(0.0, 0.95)).toColor();
        final darkAcc = hsl.withLightness((hsl.lightness - 0.14).clamp(0.1, 0.85)).toColor();
        final surfaceColor = Color.lerp(_customBg, _customCard, 0.5) ?? _customCard;
        return AppThemePalette(
          brightness: _customIsDark ? Brightness.dark : Brightness.light,
          bg: _customBg,
          surface: surfaceColor,
          card: _customCard,
          accent: _customAccent,
          accentLight: lightAcc,
          accentDark: darkAcc,
          border: _customAccent.withValues(alpha: 0.35),
          textPrimary: _customIsDark ? Colors.white : Colors.black87,
          textSecondary: _customIsDark ? const Color(0xFFC8D0DC) : Colors.black54,
        );
    }
  }

  ThemeData buildThemeData() => LuxuryTheme.fromPalette(palette);
}

class LuxuryTheme {
  static ThemeData fromPalette(AppThemePalette p) {
    final isDark = p.isDark;
    return ThemeData(
      brightness: p.brightness,
      scaffoldBackgroundColor: p.bg,
      primaryColor: p.accent,
      cardColor: p.card,
      colorScheme: isDark
          ? ColorScheme.dark(
              primary: p.accent,
              secondary: p.accentLight,
              surface: p.surface,
            )
          : ColorScheme.light(
              primary: p.accent,
              secondary: p.accentLight,
              surface: p.surface,
            ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cinzel(
          color: isDark ? p.accentLight : p.accentDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 2.0,
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: GoogleFonts.cinzel(
          color: isDark ? p.accentLight : p.accentDark,
          fontSize: 26,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
        headlineMedium: GoogleFonts.cinzel(
          color: isDark ? p.accentLight : p.accentDark,
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
        titleMedium: GoogleFonts.montserrat(
          color: p.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: GoogleFonts.montserrat(
          color: p.textSecondary,
          fontSize: 14,
        ),
        bodySmall: GoogleFonts.montserrat(
          color: p.textSecondary.withValues(alpha: 0.75),
          fontSize: 12,
        ),
      ),
    );
  }

  static ThemeData get darkTheme => fromPalette(ThemeController().paletteFor(AppThemePreset.luxuryDark));
  static ThemeData get lightTheme => fromPalette(ThemeController().paletteFor(AppThemePreset.luxuryLight));
}
