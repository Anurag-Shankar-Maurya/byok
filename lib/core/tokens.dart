import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Theme-aware fields. Non-const so they can be swapped for dark mode and
  // the user-selected accent. Updated via [apply] before MaterialApp builds.
  static Color bg = const Color(0xFFF0F0F0);
  static Color surface = const Color(0xFFFFFFFF);
  static Color surfaceTint = const Color(0xFFF7F7F7);
  static Color textPrimary = const Color(0xFF000000);
  static Color textMuted = const Color(0xFF555555);
  static Color textPlaceholder = const Color(0xFF8E8E8E);
  static Color textPlaceholder2 = const Color(0xFF949494);
  static Color divider = const Color(0xFFD9D9D9);
  static Color dividerSoft = const Color(0xFFECECEC);
  static Color dividerSofter = const Color(0xFFF0F0F0);
  static Color accent = const Color(0xFF0097DD);
  static Color accentLight = const Color(0xFF00B6FF);
  static Color danger = const Color(0xFFD24545);
  static Color dangerBg = const Color(0xFFFDEAEA);
  static Color dangerText = const Color(0xFF8A1F1F);
  static Color dangerText2 = const Color(0xFF7C2A2A);
  static Color dangerBorder = const Color(0xFFF5C8C8);
  static Color success = const Color(0xFF1F8A4E);
  static Color successBg = const Color(0xFFE5F6EC);
  static Color warnBg = const Color(0xFFFFF4D6);
  static Color warnText = const Color(0xFF9A6E00);
  static Color infoBg = const Color(0xFFEAF6FD);
  static Color infoText = const Color(0xFF0070A8);

  // Code block / keyboard / provider tones — unchanged across themes.
  static const codeBg = Color(0xFF1A1A1C);
  static const codeText = Color(0xFFE8E8E8);
  static const codeKeyword = Color(0xFF7BA0FF);
  static const codeString = Color(0xFFFFB86C);
  static const keyboardBg = Color(0xFFD1D5DB);
  static const keyboardDark = Color(0xFFABB0BC);

  static const Map<String, Color> providers = {
    'openai': Color(0xFF10A37F),
    'anthropic': Color(0xFFCC785C),
    'qwen': Color(0xFF615CED),
    'mistral': Color(0xFFFA520F),
    'google': Color(0xFF4285F4),
    'gemini': Color(0xFF4285F4),
    'groq': Color(0xFFF55036),
    'xai': Color(0xFF000000),
    'custom': Color(0xFF8E8E8E),
  };

  static Color providerColor(String slug) {
    final s = slug.toLowerCase();
    for (final e in providers.entries) {
      if (s.contains(e.key)) return e.value;
    }
    final h = slug.codeUnits.fold<int>(0, (a, b) => (a + b) & 0xff);
    return HSLColor.fromAHSL(1, (h * 2.0) % 360, 0.55, 0.5).toColor();
  }

  /// Apply the user's chosen brightness and accent. Call once per app build.
  static void apply({required Brightness brightness, required Color accentColor}) {
    accent = accentColor;
    final hsl = HSLColor.fromColor(accentColor);
    accentLight = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation + 0.05).clamp(0.0, 1.0))
        .toColor();

    if (brightness == Brightness.dark) {
      bg = const Color(0xFF111114);
      surface = const Color(0xFF1C1C1F);
      surfaceTint = const Color(0xFF222226);
      textPrimary = const Color(0xFFEAEAEA);
      textMuted = const Color(0xFFB5B5B5);
      textPlaceholder = const Color(0xFF8A8A8E);
      textPlaceholder2 = const Color(0xFF7A7A7E);
      divider = const Color(0xFF333338);
      dividerSoft = const Color(0xFF2A2A2E);
      dividerSofter = const Color(0xFF222226);
      dangerBg = const Color(0xFF3A1F1F);
      dangerText = const Color(0xFFF5B5B5);
      dangerText2 = const Color(0xFFEAA0A0);
      dangerBorder = const Color(0xFF5A2A2A);
      successBg = const Color(0xFF153A28);
      warnBg = const Color(0xFF3A2F0F);
      warnText = const Color(0xFFE8C66A);
      infoBg = const Color(0xFF12303F);
      infoText = const Color(0xFF7CC3E5);
    } else {
      bg = const Color(0xFFF0F0F0);
      surface = const Color(0xFFFFFFFF);
      surfaceTint = const Color(0xFFF7F7F7);
      textPrimary = const Color(0xFF000000);
      textMuted = const Color(0xFF555555);
      textPlaceholder = const Color(0xFF8E8E8E);
      textPlaceholder2 = const Color(0xFF949494);
      divider = const Color(0xFFD9D9D9);
      dividerSoft = const Color(0xFFECECEC);
      dividerSofter = const Color(0xFFF0F0F0);
      dangerBg = const Color(0xFFFDEAEA);
      dangerText = const Color(0xFF8A1F1F);
      dangerText2 = const Color(0xFF7C2A2A);
      dangerBorder = const Color(0xFFF5C8C8);
      successBg = const Color(0xFFE5F6EC);
      warnBg = const Color(0xFFFFF4D6);
      warnText = const Color(0xFF9A6E00);
      infoBg = const Color(0xFFEAF6FD);
      infoText = const Color(0xFF0070A8);
    }
  }
}

class AppText {
  static TextStyle _u({double size = 14, FontWeight w = FontWeight.w400, Color? c, double? h, double? ls}) {
    return GoogleFonts.ubuntu(fontSize: size, fontWeight: w, color: c ?? AppColors.textPrimary, height: h, letterSpacing: ls);
  }

  static TextStyle body({double size = 14, Color? color, FontWeight w = FontWeight.w400, double? h}) =>
      _u(size: size, c: color, w: w, h: h);
  static TextStyle medium({double size = 16, Color? color, double? ls}) =>
      _u(size: size, c: color, w: FontWeight.w500, ls: ls);
  static TextStyle muted({double size = 13}) => _u(size: size, c: AppColors.textPlaceholder);
  static TextStyle caption() => _u(size: 12, c: AppColors.textPlaceholder);
  static TextStyle hero(String _) => _u(size: 22, c: AppColors.textPrimary, w: FontWeight.w500);
  static TextStyle sectionLabel() =>
      _u(size: 13, c: AppColors.textPlaceholder, w: FontWeight.w500, ls: 0.78);
  static TextStyle mono({double size = 13, Color? color}) =>
      GoogleFonts.ubuntuMono(fontSize: size, color: color ?? AppColors.textPrimary);
}

class AppRadii {
  static BorderRadius xs = BorderRadius.circular(6);
  static BorderRadius sm = BorderRadius.circular(10);
  static BorderRadius md = BorderRadius.circular(14);
  static BorderRadius lg = BorderRadius.circular(16);
  static BorderRadius xl = BorderRadius.circular(20);
  static BorderRadius pill = BorderRadius.circular(50);
}

class AppShadows {
  static const card = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const elevated = [
    BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static List<BoxShadow> get accentGlow => [
        BoxShadow(color: AppColors.accent.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 8)),
      ];
  static const sheet = [
    BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, -8)),
  ];
  static const modal = [
    BoxShadow(color: Color(0x40000000), blurRadius: 60, offset: Offset(0, 24)),
  ];
}
