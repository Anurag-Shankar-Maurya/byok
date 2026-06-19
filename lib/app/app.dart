import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/tokens.dart';
import '../state/providers.dart';
import 'router.dart';

class ByokApp extends ConsumerWidget {
  const ByokApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;
    final accent = ref.watch(accentColorProvider);
    final mode = settings?.themeMode ?? ThemeMode.light;
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final brightness = switch (mode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platformBrightness,
    };

    final appTheme = brightness == Brightness.dark
        ? AppTheme.dark(accentColor: accent)
        : AppTheme.light(accentColor: accent);

    // Keep legacy statics in sync (used by AppShadows.accentGlow getter).
    AppColors.accent = appTheme.accent;
    AppColors.accentLight = appTheme.accentLight;
    AppColors.textPrimary = appTheme.textPrimary;
    AppColors.textPlaceholder = appTheme.textPlaceholder;

    final lightTheme = _buildThemeData(Brightness.light, AppTheme.light(accentColor: accent), accent);
    final darkTheme = _buildThemeData(Brightness.dark, AppTheme.dark(accentColor: accent), accent);

    return MaterialApp.router(
      title: 'BYOK',
      themeMode: mode,
      theme: lightTheme,
      darkTheme: darkTheme,
      builder: (context, child) {
        final scale = settings?.textScale ?? 1.0;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }

  ThemeData _buildThemeData(Brightness brightness, AppTheme appTheme, Color accent) {
    final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: appTheme.bg,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return brightness == Brightness.dark ? const Color(0xFFD1D1D6) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return appTheme.accent;
          return brightness == Brightness.dark ? const Color(0xFF39393D) : const Color(0xFFE9E9EA);
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      extensions: [appTheme],
    );
  }
}
