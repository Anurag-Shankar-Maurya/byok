import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class FirstKeyPage extends ConsumerStatefulWidget {
  const FirstKeyPage({super.key});

  @override
  ConsumerState<FirstKeyPage> createState() => _FirstKeyPageState();
}

class _FirstKeyPageState extends ConsumerState<FirstKeyPage> {
  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(providerCatalogProvider);
    
    // Auto-navigate to home if a key is added
    ref.listen(keysProvider, (prev, next) {
      if (next.asData?.value.isNotEmpty ?? false) {
        context.go('/home');
      }
    });

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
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
                    'Pick a provider to get started. You can add more later in Settings.',
                    style: AppText.body(size: 15, color: context.appColors.textMuted, h: 1.4),
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: catalog.when(
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, _) => Center(child: Text('$e')),
                      data: (cat) {
                        final notes = {
                          'openai': 'Most popular, balanced models',
                          'anthropic': 'Excellent reasoning with Claude',
                          'google-gemini': 'Fast & high-context Gemini',
                          'qwen': 'Top-tier open weights from Alibaba',
                          'mistral': 'Efficient and powerful models',
                          'custom': 'Any OpenAI-compatible endpoint',
                        };
                        final featured = cat.featured.where((p) => p.isFromAsset).toList();
                        return ListView.separated(
                          itemCount: featured.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, i) {
                            final p = featured[i];
                            return CardBox(
                              padding: EdgeInsets.zero,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () => context.push('/settings/keys/add?provider=${p.slug}'),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  child: Row(
                                    children: [
                                      ProviderDot(slug: p.slug, letter: p.letter, size: 42, radius: 12),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(p.displayName, style: AppText.medium(size: 16)),
                                            const SizedBox(height: 2),
                                            Text(notes[p.slug] ?? p.slug,
                                                style: AppText.caption().copyWith(color: context.appColors.textPlaceholder)),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chevron_right, size: 20, color: context.appColors.textPlaceholder),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 6, height: 6, decoration: BoxDecoration(color: context.appColors.divider, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Container(width: 24, height: 6, decoration: BoxDecoration(color: context.appColors.accent, borderRadius: BorderRadius.circular(3))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        final settings = await ref.read(settingsProvider.future);
                        await ref.read(settingsProvider.notifier).save(settings.copyWith(onboarded: true));
                        if (context.mounted) {
                          context.go('/home');
                        }
                      },
                      child: Text("I'll do this later",
                          style: AppText.medium(size: 14, color: context.appColors.accent)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
