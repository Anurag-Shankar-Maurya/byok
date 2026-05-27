import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});
  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    final start = DateTime.now();
    final keyRepo = ref.read(keyRepoProvider);
    final settings = await ref.read(settingsProvider.future);
    final has = await keyRepo.hasAny();
    final elapsed = DateTime.now().difference(start);
    final wait = const Duration(milliseconds: 1200) - elapsed;
    if (wait > Duration.zero) await Future.delayed(wait);
    if (!mounted) return;
    context.go((has || settings.onboarded) ? '/home' : '/welcome');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ByokLogo(size: 140, radius: 32, glyphSize: 56),
                  const SizedBox(height: 20),
                  Text('BYOK', style: AppText.medium(size: 28)),
                  const SizedBox(height: 6),
                  Text('BRING YOUR OWN KEY',
                      style: AppText.body(size: 14, color: context.appColors.textPlaceholder)
                          .copyWith(letterSpacing: 0.84)),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 80,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < 3; i++) ...[
                    _Dot(delay: i * 200),
                    if (i < 2) const SizedBox(width: 8),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = ((_c.value * 1200 - widget.delay) / 1200).clamp(0.0, 1.0);
        final v = (t < 0.5) ? t * 2 : (1 - (t - 0.5) * 2);
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: context.appColors.accent.withValues(alpha: 0.3 + 0.7 * v),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
