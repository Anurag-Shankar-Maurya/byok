import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).asData?.value;
    if (settings == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'Appearance'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    children: [
                      const SectionLabel('Theme'),
                      Row(
                        children: [
                          _themeCard(context, ref, 'Light', ThemeMode.light, const Color(0xFFF4F4F5), settings.themeMode == ThemeMode.light),
                          const SizedBox(width: 10),
                          _themeCard(context, ref, 'Dark', ThemeMode.dark, const Color(0xFF09090B), settings.themeMode == ThemeMode.dark),
                          const SizedBox(width: 10),
                          _themeCard(context, ref, 'System', ThemeMode.system, const Color(0xFFF4F4F5), settings.themeMode == ThemeMode.system, gradient: true),
                        ],
                      ),
                      const SectionLabel('Accent'),
                      CardBox(
                        padding: const EdgeInsets.all(16),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (var i = 0; i < accentSwatches.length; i++)
                              GestureDetector(
                                onTap: () => ref.read(settingsProvider.notifier).save(settings.copyWith(accentIndex: i)),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: accentSwatches[i],
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: i == settings.accentIndex ? context.appColors.surface : Colors.transparent,
                                      width: i == settings.accentIndex ? 3 : 0,
                                    ),
                                    boxShadow: i == settings.accentIndex
                                        ? [
                                            BoxShadow(
                                              color: accentSwatches[i].withValues(alpha: 0.4),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            )
                                          ]
                                        : null,
                                  ),
                                  child: i == settings.accentIndex
                                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                                      : null,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SectionLabel('Text size'),
                      CardBox(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                        child: Row(
                          children: [
                            Text('A', style: AppText.body(size: 13, color: context.appColors.textPlaceholder)),
                            Expanded(
                              child: Slider(
                                value: settings.textScale,
                                min: 0.85,
                                max: 1.3,
                                activeColor: context.appColors.accent,
                                onChanged: (v) => ref.read(settingsProvider.notifier).save(settings.copyWith(textScale: v)),
                              ),
                            ),
                            Text('A', style: AppText.body(size: 22, color: context.appColors.textPlaceholder)),
                          ],
                        ),
                      ),
                      const SectionLabel('Chat bubbles'),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: context.appColors.surfaceTint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: context.appColors.accent,
                                  boxShadow: context.appColors.accentGlow,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                    bottomRight: Radius.circular(4),
                                  ),
                                ),
                                child: Text('Hi, how are you?', style: AppText.body(size: 14, color: Colors.white)),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: context.appColors.surface,
                                  boxShadow: AppShadows.card,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(4),
                                    bottomRight: Radius.circular(16),
                                  ),
                                ),
                                child: Text("Doing great — what's up?", style: AppText.body(size: 14)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _themeCard(BuildContext context, WidgetRef ref, String name, ThemeMode mode, Color bg, bool selected, {bool gradient = false}) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          final s = ref.read(settingsProvider).asData!.value;
          ref.read(settingsProvider.notifier).save(s.copyWith(themeMode: mode));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? context.appColors.accent : context.appColors.dividerSoft, width: selected ? 2 : 1),
            boxShadow: selected ? context.appColors.accentGlow : AppShadows.card,
          ),
          child: Column(
            children: [
              Container(
                height: 86,
                decoration: BoxDecoration(
                  gradient: gradient
                      ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF4F4F5), Color(0xFF09090B)])
                      : null,
                  color: gradient ? null : bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: context.appColors.dividerSofter, width: 1),
                ),
                child: selected 
                  ? Align(
                      alignment: Alignment.topRight, 
                      child: Padding(
                        padding: const EdgeInsets.all(6), 
                        child: Icon(Icons.check_circle, color: context.appColors.accent, size: 20)
                      )
                    ) 
                  : null,
              ),
              const SizedBox(height: 10),
              Text(name, style: AppText.medium(size: 14, color: selected ? context.appColors.textPrimary : context.appColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

