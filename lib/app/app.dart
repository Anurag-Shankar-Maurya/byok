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
    final base = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.light);
    final dark = ColorScheme.fromSeed(seedColor: accent, brightness: Brightness.dark);
    return MaterialApp.router(
      title: 'BYOK',
      themeMode: settings?.themeMode ?? ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: base,
        scaffoldBackgroundColor: AppColors.bg,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: dark,
        scaffoldBackgroundColor: const Color(0xFF111114),
      ),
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
}
