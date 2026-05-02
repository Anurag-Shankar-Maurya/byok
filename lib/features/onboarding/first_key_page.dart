import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class FirstKeyPage extends ConsumerWidget {
  const FirstKeyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(providerCatalogProvider);
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Text('Step 2 of 2', style: AppText.body(size: 13, color: context.appColors.textPlaceholder))),
              const SizedBox(height: 26),
              Text('Add your first key.', style: AppText.medium(size: 26).copyWith(letterSpacing: -0.3)),
              const SizedBox(height: 10),
              Text(
                'You can add more later in Settings. Pick a provider you already have an account with.',
                style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: catalog.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('$e')),
                  data: (cat) {
                    final notes = {
                      'openai': 'Most popular',
                      'anthropic': 'Claude models',
                      'qwen': 'Free tier available',
                      'google-gemini': 'Gemini',
                      'custom': 'Bring any URL',
                    };
                    final featured = cat.featured.where((p) => p.slug != 'mistral' && p.slug != 'groq' && p.slug != 'xai').toList();
                    return ListView.separated(
                      itemCount: featured.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final p = featured[i];
                        return CardBox(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: InkWell(
                            onTap: () => context.go('/settings/keys/add?provider=${p.slug}'),
                            child: Row(
                              children: [
                                ProviderDot(slug: p.slug, letter: p.letter, size: 40, radius: 11),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.displayName, style: AppText.medium(size: 16)),
                                      const SizedBox(height: 2),
                                      Text(notes[p.slug] ?? p.slug,
                                          style: AppText.caption()),
                                    ],
                                  ),
                                ),
                                Icon(Symbols.chevron_right, size: 22, color: context.appColors.textPlaceholder),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/home'),
                  child: Text("I'll do this later",
                      style: AppText.medium(size: 14, color: context.appColors.accent)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
