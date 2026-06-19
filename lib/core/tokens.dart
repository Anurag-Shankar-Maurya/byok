import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── AppTheme ──────────────────────────────────────────────────────────────────
// ThemeExtension that carries every brand color. Registered on MaterialApp's
// ThemeData so Flutter's InheritedWidget system notifies every widget that
// calls `context.appColors` whenever the user changes theme or accent.

class AppTheme extends ThemeExtension<AppTheme> {
  const AppTheme({
    required this.bg,
    required this.surface,
    required this.surfaceTint,
    required this.textPrimary,
    required this.textMuted,
    required this.textPlaceholder,
    required this.textPlaceholder2,
    required this.divider,
    required this.dividerSoft,
    required this.dividerSofter,
    required this.accent,
    required this.accentLight,
    required this.danger,
    required this.dangerBg,
    required this.dangerText,
    required this.dangerText2,
    required this.dangerBorder,
    required this.success,
    required this.successBg,
    required this.warnBg,
    required this.warnText,
    required this.infoBg,
    required this.infoText,
  });

  final Color bg;
  final Color surface;
  final Color surfaceTint;
  final Color textPrimary;
  final Color textMuted;
  final Color textPlaceholder;
  final Color textPlaceholder2;
  final Color divider;
  final Color dividerSoft;
  final Color dividerSofter;
  final Color accent;
  final Color accentLight;
  final Color danger;
  final Color dangerBg;
  final Color dangerText;
  final Color dangerText2;
  final Color dangerBorder;
  final Color success;
  final Color successBg;
  final Color warnBg;
  final Color warnText;
  final Color infoBg;
  final Color infoText;

  // Code / keyboard tokens never change with theme.
  static const codeBg = Color(0xFF1A1A1C);
  static const codeText = Color(0xFFE8E8E8);
  static const codeKeyword = Color(0xFF7BA0FF);
  static const codeString = Color(0xFFFFB86C);
  static const keyboardBg = Color(0xFFD1D5DB);
  static const keyboardDark = Color(0xFFABB0BC);

  List<BoxShadow> get accentGlow => [
        BoxShadow(color: accent.withValues(alpha: 0.30), blurRadius: 20, offset: const Offset(0, 8)),
      ];

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0A000000), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const List<BoxShadow> elevated = [
    BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const List<BoxShadow> sheet = [
    BoxShadow(color: Color(0x40000000), blurRadius: 30, offset: Offset(0, -8)),
  ];
  static const List<BoxShadow> modal = [
    BoxShadow(color: Color(0x40000000), blurRadius: 60, offset: Offset(0, 24)),
  ];

  factory AppTheme.light({required Color accentColor}) {
    final hsl = HSLColor.fromColor(accentColor);
    final al = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation + 0.05).clamp(0.0, 1.0))
        .toColor();
    final ibg = hsl.withLightness(0.96).withSaturation((hsl.saturation * 0.4).clamp(0, 1)).toColor();
    final itx = hsl.withLightness((hsl.lightness - 0.1).clamp(0, 0.5)).toColor();

    return AppTheme(
      bg: const Color(0xFFF4F4F5),
      surface: const Color(0xFFFFFFFF),
      surfaceTint: const Color(0xFFF9F9FB),
      textPrimary: const Color(0xFF000000),
      textMuted: const Color(0xFF4A4A4D),
      textPlaceholder: const Color(0xFF71717A),
      textPlaceholder2: const Color(0xFF878791),
      divider: const Color(0xFFD9D9E0),
      dividerSoft: const Color(0xFFEBEBEF),
      dividerSofter: const Color(0xFFF4F4F5),
      accent: accentColor,
      accentLight: al,
      danger: const Color(0xFFD24545),
      dangerBg: const Color(0xFFFDEAEA),
      dangerText: const Color(0xFF8A1F1F),
      dangerText2: const Color(0xFF7C2A2A),
      dangerBorder: const Color(0xFFF5C8C8),
      success: const Color(0xFF1F8A4E),
      successBg: const Color(0xFFE5F6EC),
      warnBg: const Color(0xFFFFF4D6),
      warnText: const Color(0xFF9A6E00),
      infoBg: ibg,
      infoText: itx,
    );
  }

  factory AppTheme.dark({required Color accentColor}) {
    final hsl = HSLColor.fromColor(accentColor);
    final al = hsl
        .withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0))
        .withSaturation((hsl.saturation + 0.05).clamp(0.0, 1.0))
        .toColor();
    final ibg = hsl.withLightness(0.18).withSaturation((hsl.saturation * 0.4).clamp(0, 1)).toColor();
    final itx = hsl.withLightness(0.7).toColor();

    return AppTheme(
      bg: const Color(0xFF09090B),
      surface: const Color(0xFF18181B),
      surfaceTint: const Color(0xFF27272A),
      textPrimary: const Color(0xFFFAFAFA),
      textMuted: const Color(0xFFA1A1AA),
      textPlaceholder: const Color(0xFF71717A),
      textPlaceholder2: const Color(0xFF52525B),
      divider: const Color(0xFF3F3F46),
      dividerSoft: const Color(0xFF27272A),
      dividerSofter: const Color(0xFF18181B),
      accent: accentColor,
      accentLight: al,
      danger: const Color(0xFFD24545),
      dangerBg: const Color(0xFF3A1F1F),
      dangerText: const Color(0xFFF5B5B5),
      dangerText2: const Color(0xFFEAA0A0),
      dangerBorder: const Color(0xFF5A2A2A),
      success: const Color(0xFF1F8A4E),
      successBg: const Color(0xFF153A28),
      warnBg: const Color(0xFF3A2F0F),
      warnText: const Color(0xFFE8C66A),
      infoBg: ibg,
      infoText: itx,
    );
  }

  @override
  AppTheme copyWith({
    Color? bg, Color? surface, Color? surfaceTint,
    Color? textPrimary, Color? textMuted, Color? textPlaceholder, Color? textPlaceholder2,
    Color? divider, Color? dividerSoft, Color? dividerSofter,
    Color? accent, Color? accentLight,
    Color? danger, Color? dangerBg, Color? dangerText, Color? dangerText2, Color? dangerBorder,
    Color? success, Color? successBg,
    Color? warnBg, Color? warnText,
    Color? infoBg, Color? infoText,
  }) => AppTheme(
    bg: bg ?? this.bg, surface: surface ?? this.surface, surfaceTint: surfaceTint ?? this.surfaceTint,
    textPrimary: textPrimary ?? this.textPrimary, textMuted: textMuted ?? this.textMuted,
    textPlaceholder: textPlaceholder ?? this.textPlaceholder, textPlaceholder2: textPlaceholder2 ?? this.textPlaceholder2,
    divider: divider ?? this.divider, dividerSoft: dividerSoft ?? this.dividerSoft, dividerSofter: dividerSofter ?? this.dividerSofter,
    accent: accent ?? this.accent, accentLight: accentLight ?? this.accentLight,
    danger: danger ?? this.danger, dangerBg: dangerBg ?? this.dangerBg,
    dangerText: dangerText ?? this.dangerText, dangerText2: dangerText2 ?? this.dangerText2, dangerBorder: dangerBorder ?? this.dangerBorder,
    success: success ?? this.success, successBg: successBg ?? this.successBg,
    warnBg: warnBg ?? this.warnBg, warnText: warnText ?? this.warnText,
    infoBg: infoBg ?? this.infoBg, infoText: infoText ?? this.infoText,
  );

  @override
  AppTheme lerp(AppTheme? other, double t) {
    if (other == null) return this;
    return AppTheme(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceTint: Color.lerp(surfaceTint, other.surfaceTint, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textPlaceholder: Color.lerp(textPlaceholder, other.textPlaceholder, t)!,
      textPlaceholder2: Color.lerp(textPlaceholder2, other.textPlaceholder2, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      dividerSoft: Color.lerp(dividerSoft, other.dividerSoft, t)!,
      dividerSofter: Color.lerp(dividerSofter, other.dividerSofter, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerBg: Color.lerp(dangerBg, other.dangerBg, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      dangerText2: Color.lerp(dangerText2, other.dangerText2, t)!,
      dangerBorder: Color.lerp(dangerBorder, other.dangerBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      successBg: Color.lerp(successBg, other.successBg, t)!,
      warnBg: Color.lerp(warnBg, other.warnBg, t)!,
      warnText: Color.lerp(warnText, other.warnText, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
    );
  }
}

// ── Legacy static class ───────────────────────────────────────────────────────
// Kept for AppShadows.accentGlow getter and AppText defaults.
// Widgets must NOT use these directly — use context.appColors instead.
class AppColors {
  static Color accent = const Color(0xFF0097DD);
  static Color accentLight = const Color(0xFF00B6FF);
  static Color textPrimary = const Color(0xFF000000);
  static Color textPlaceholder = const Color(0xFF8E8E8E);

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
}

// ── Context extension ─────────────────────────────────────────────────────────
extension AppThemeContext on BuildContext {
  AppTheme get appColors => Theme.of(this).extension<AppTheme>()!;
}

// ── AppText ───────────────────────────────────────────────────────────────────
class AppText {
  static TextStyle _u({double size = 14, FontWeight w = FontWeight.w400, Color? c, double? h, double? ls}) {
    return GoogleFonts.ubuntu(fontSize: size, fontWeight: w, color: c ?? AppColors.textPrimary, height: h, letterSpacing: ls);
  }

  static TextStyle body({double size = 14, Color? color, FontWeight w = FontWeight.w400, double? h}) =>
      _u(size: size, c: color, w: w, h: h);
  static TextStyle medium({double size = 16, Color? color, double? ls}) =>
      _u(size: size, c: color, w: FontWeight.w500, ls: ls);
  static TextStyle bold({double size = 16, Color? color}) =>
      _u(size: size, c: color, w: FontWeight.bold);
  static TextStyle muted({double size = 13, Color? color}) => _u(size: size, c: color ?? AppColors.textPlaceholder);
  static TextStyle caption({Color? color}) => _u(size: 12, c: color ?? AppColors.textPlaceholder);
  static TextStyle hero(String _, {Color? color}) => _u(size: 22, c: color ?? AppColors.textPrimary, w: FontWeight.w500);
  static TextStyle sectionLabel({Color? color}) =>
      _u(size: 13, c: color ?? AppColors.textPlaceholder, w: FontWeight.w500, ls: 0.78);
  static TextStyle mono({double size = 13, Color? color}) =>
      GoogleFonts.ubuntuMono(fontSize: size, color: color ?? AppColors.textPrimary);
}

// ── AppRadii / AppShadows ─────────────────────────────────────────────────────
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
