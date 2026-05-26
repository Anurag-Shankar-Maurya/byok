import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../state/providers.dart';
import 'image_cache.dart';
import 'tokens.dart';

class ByokLogo extends StatelessWidget {
  final double size;
  final double radius;
  final double glyphSize;
  final String? heroTag;
  const ByokLogo({super.key, this.size = 84, this.radius = 22, this.glyphSize = 40, this.heroTag = 'brand-logo'});

  @override
  Widget build(BuildContext context) {
    Widget logo = Material(
      type: MaterialType.transparency,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [context.appColors.accent, context.appColors.accentLight],
          ),
          boxShadow: [
            BoxShadow(color: context.appColors.accent.withValues(alpha: 0.30), blurRadius: 24, offset: const Offset(0, 12)),
          ],
        ),
        child: Center(
          child: Text('⌘',
              style: AppText.medium(size: glyphSize, color: Colors.white)),
        ),
      ),
    );

    if (heroTag != null) {
      return Hero(
        tag: heroTag!,
        flightShuttleBuilder: (flightContext, animation, flightDirection, fromHeroContext, toHeroContext) {
          return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              return logo;
            },
          );
        },
        child: logo,
      );
    }
    return logo;
  }
}

class CachedProviderIcon extends StatefulWidget {
  final String url;
  final double size;
  final double radius;
  final Widget fallback;

  const CachedProviderIcon({
    super.key,
    required this.url,
    required this.size,
    required this.radius,
    required this.fallback,
  });

  @override
  State<CachedProviderIcon> createState() => _CachedProviderIconState();
}

class _CachedProviderIconState extends State<CachedProviderIcon> {
  File? _cachedFile;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(CachedProviderIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _failed = false;
    });

    final file = await PersistentImageCache.instance.getImageFile(widget.url);

    if (!mounted) return;
    setState(() {
      _cachedFile = file;
      _failed = file == null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _failed || _cachedFile == null) {
      return widget.fallback;
    }

    final isSvg = widget.url.toLowerCase().contains('.svg');

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.radius),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: isSvg
            ? SvgPicture.file(
                _cachedFile!,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.contain,
                placeholderBuilder: (_) => widget.fallback,
              )
            : Image.file(
                _cachedFile!,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.contain,
                errorBuilder: (ctx, err, stack) => widget.fallback,
              ),
      ),
    );
  }
}

class ProviderDot extends ConsumerWidget {
  final String slug;
  final String letter;
  final double size;
  final double radius;
  const ProviderDot({super.key, required this.slug, required this.letter, this.size = 36, this.radius = 10});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.providerColor(slug),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: Text(letter, style: AppText.medium(size: size * 0.42, color: Colors.white)),
    );

    final catalogAsync = ref.watch(providerCatalogProvider);
    return catalogAsync.when(
      data: (catalog) {
        final provider = catalog.bySlug(slug);
        final iconUrl = provider?.iconUrl;
        if (iconUrl != null && iconUrl.isNotEmpty) {
          return CachedProviderIcon(
            url: iconUrl,
            size: size,
            radius: radius,
            fallback: fallback,
          );
        }
        return fallback;
      },
      loading: () => fallback,
      error: (err, stack) => fallback,
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String label;
  const SectionLabel(this.label, {super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
      child: Text(label.toUpperCase(),
          style: AppText.sectionLabel(color: context.appColors.textPlaceholder).copyWith(letterSpacing: 0.78)),
    );
  }
}

class SettingsRow extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String? subtitle;
  final String? value;
  final bool danger;
  final bool last;
  final VoidCallback? onTap;
  final bool showChevron;
  final Widget? trailing;
  final bool enabled;
  final Color? iconColor;

  const SettingsRow({
    super.key,
    this.icon,
    required this.label,
    this.subtitle,
    this.value,
    this.danger = false,
    this.last = false,
    this.onTap,
    this.showChevron = true,
    this.trailing,
    this.enabled = true,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: context.appColors.dividerSofter)),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: danger ? context.appColors.dangerBg : null,
                    gradient: danger
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [iconColor ?? context.appColors.accent, iconColor?.withValues(alpha: 0.6) ?? context.appColors.accentLight],
                          ),
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: danger
                        ? null
                        : [
                            BoxShadow(
                              color: (iconColor ?? context.appColors.accent).withValues(alpha: 0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            )
                          ],
                  ),
                  child: Icon(icon, size: 18, color: danger ? context.appColors.danger : Colors.white),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label,
                        style: AppText.body(size: 17, color: danger ? context.appColors.danger : context.appColors.textPrimary)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppText.body(size: 14, color: context.appColors.textPlaceholder)),
                    ],
                  ],
                ),
              ),
              if (value != null) Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(value!, style: AppText.body(size: 15, color: context.appColors.textPlaceholder)),
              ),
              if (trailing != null) trailing!
              else if (showChevron)
                Icon(Icons.chevron_right, size: 22, color: context.appColors.textPlaceholder),
            ],
          ),
        ),
      ),
    );
  }
}

class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final double radius;
  const CardBox({super.key, required this.child, this.padding, this.radius = 16});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class PrimaryPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  const PrimaryPillButton({super.key, required this.label, this.icon, this.onTap, this.height = 56});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(height / 2),
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: context.appColors.accent,
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: AppShadows.accentGlow,
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 22, color: Colors.white),
              const SizedBox(width: 8),
            ],
            Text(label, style: AppText.medium(size: 17, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class SecondaryPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final double height;
  final Color? textColor;
  const SecondaryPillButton({super.key, required this.label, this.icon, this.onTap, this.height = 52, this.textColor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(height / 2),
      onTap: onTap,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: context.appColors.surface,
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: context.appColors.dividerSoft),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: textColor ?? context.appColors.textPrimary),
              const SizedBox(width: 6),
            ],
            Text(label, style: AppText.medium(size: 16, color: textColor ?? context.appColors.textPrimary)),
          ],
        ),
      ),
    );
  }
}

class BlinkingCursor extends StatefulWidget {
  final double width;
  final double height;
  final Color? color;
  const BlinkingCursor({super.key, this.width = 8, this.height = 16, this.color});
  @override
  State<BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<BlinkingCursor> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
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
      builder: (_, _) => Opacity(
        opacity: _c.value < 0.5 ? 1 : 0,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: widget.color ?? context.appColors.accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ),
    );
  }
}

class PulsingDot extends StatefulWidget {
  final double size;
  final Color? color;
  const PulsingDot({super.key, this.size = 6, this.color});
  @override
  State<PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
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
        final t = _c.value;
        final scale = 1 + 0.6 * (1 - (2 * t - 1).abs());
        final op = 1 - 0.6 * (1 - (2 * t - 1).abs());
        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: op,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(color: widget.color ?? context.appColors.accent, shape: BoxShape.circle),
            ),
          ),
        );
      },
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const StatusBadge({super.key, required this.text, required this.bg, required this.fg});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: AppText.medium(size: 11, color: fg)),
    );
  }
}

class ModelBadge extends StatelessWidget {
  final String badge;
  const ModelBadge({super.key, required this.badge});
  @override
  Widget build(BuildContext context) {
    final colors = badge == 'FAST'
        ? (context.appColors.warnBg, context.appColors.warnText)
        : (context.appColors.infoBg, context.appColors.infoText);
    return StatusBadge(text: badge, bg: colors.$1, fg: colors.$2);
  }
}

class BottomSheetHandle extends StatelessWidget {
  const BottomSheetHandle({super.key});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.fromLTRB(0, 10, 0, 14),
        width: 60,
        height: 5,
        decoration: BoxDecoration(
          color: context.appColors.divider,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }
}

class ScreenHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;
  const ScreenHeader({super.key, required this.title, this.onBack, this.actions = const []});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: Text(title, style: AppText.medium(size: 22, color: context.appColors.textPrimary)),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: Icon(Icons.arrow_back, size: 26, color: context.appColors.textPrimary),
              onPressed: onBack ?? () => Navigator.of(context).maybePop(),
            ),
          ),
          if (actions.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: Row(mainAxisSize: MainAxisSize.min, children: actions),
            ),
        ],
      ),
    );
  }
}
