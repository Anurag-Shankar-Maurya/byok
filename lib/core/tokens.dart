import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFFF0F0F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceTint = Color(0xFFF7F7F7);
  static const textPrimary = Color(0xFF000000);
  static const textMuted = Color(0xFF555555);
  static const textPlaceholder = Color(0xFF8E8E8E);
  static const textPlaceholder2 = Color(0xFF949494);
  static const divider = Color(0xFFD9D9D9);
  static const dividerSoft = Color(0xFFECECEC);
  static const dividerSofter = Color(0xFFF0F0F0);
  static const accent = Color(0xFF0097DD);
  static const accentLight = Color(0xFF00B6FF);
  static const danger = Color(0xFFD24545);
  static const dangerBg = Color(0xFFFDEAEA);
  static const dangerText = Color(0xFF8A1F1F);
  static const dangerText2 = Color(0xFF7C2A2A);
  static const dangerBorder = Color(0xFFF5C8C8);
  static const success = Color(0xFF1F8A4E);
  static const successBg = Color(0xFFE5F6EC);
  static const warnBg = Color(0xFFFFF4D6);
  static const warnText = Color(0xFF9A6E00);
  static const infoBg = Color(0xFFEAF6FD);
  static const infoText = Color(0xFF0070A8);
  static const codeBg = Color(0xFF1A1A1C);
  static const codeText = Color(0xFFE8E8E8);
  static const codeKeyword = Color(0xFF7BA0FF);
  static const codeString = Color(0xFFFFB86C);
  static const keyboardBg = Color(0xFFD1D5DB);
  static const keyboardDark = Color(0xFFABB0BC);

  // Provider colors (well-known)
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
    // hash fallback
    final h = slug.codeUnits.fold<int>(0, (a, b) => (a + b) & 0xff);
    return HSLColor.fromAHSL(1, (h * 2.0) % 360, 0.55, 0.5).toColor();
  }
}

class AppText {
  static TextStyle _u({double size = 14, FontWeight w = FontWeight.w400, Color c = AppColors.textPrimary, double? h, double? ls}) {
    return GoogleFonts.ubuntu(fontSize: size, fontWeight: w, color: c, height: h, letterSpacing: ls);
  }

  static TextStyle body({double size = 14, Color color = AppColors.textPrimary, FontWeight w = FontWeight.w400, double? h}) =>
      _u(size: size, c: color, w: w, h: h);
  static TextStyle medium({double size = 16, Color color = AppColors.textPrimary, double? ls}) =>
      _u(size: size, c: color, w: FontWeight.w500, ls: ls);
  static TextStyle muted({double size = 13}) => _u(size: size, c: AppColors.textPlaceholder);
  static TextStyle caption() => _u(size: 12, c: AppColors.textPlaceholder);
  static TextStyle hero(String _) => _u(size: 22, c: AppColors.textPrimary, w: FontWeight.w500);
  static TextStyle sectionLabel() =>
      _u(size: 13, c: AppColors.textPlaceholder, w: FontWeight.w500, ls: 0.78);
  static TextStyle mono({double size = 13, Color color = AppColors.textPrimary}) =>
      GoogleFonts.ubuntuMono(fontSize: size, color: color);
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
  static const accentGlow = [
    BoxShadow(color: Color(0x4D0097DD), blurRadius: 20, offset: Offset(0, 8)),
  ];
  static const sheet = [
    BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, -8)),
  ];
  static const modal = [
    BoxShadow(color: Color(0x40000000), blurRadius: 60, offset: Offset(0, 24)),
  ];
}
