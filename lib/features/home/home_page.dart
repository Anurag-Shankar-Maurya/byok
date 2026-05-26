import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../chat/composer.dart';
import '../drawer/byok_drawer.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final TextEditingController _composer = TextEditingController();

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _send(String text, [List<MessagePart> attachments = const []]) async {
    final settingsFuture = ref.read(settingsProvider.future);
    final keysFuture = ref.read(keysProvider.future);
    final chatsNotifier = ref.read(chatsProvider.notifier);

    final settings = await settingsFuture;
    if (!mounted) return;
    final modelId = settings.defaultModelId;
    final keyId = modelId.split(':').first;
    final keys = await keysFuture;
    if (!mounted) return;
    final hasKey = keys.any((k) => k.id == keyId);
    if (!hasKey) {
      _showNoKey(keyId);
      return;
    }
    final chat = await chatsNotifier.create(modelId, title: text.length > 30 ? '${text.substring(0, 30)}…' : text);
    if (!mounted) return;
    final parts = [
      if (text.isNotEmpty) TextPart(text),
      ...attachments,
    ];
    chat.messages.add(Message(id: UniqueKey().toString(), role: MessageRole.user, parts: parts));
    await chatsNotifier.upsert(chat);
    if (!mounted) return;
    context.push('/chat/${chat.id}?send=1');
  }

  void _showNoKey(String slug) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: context.appColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: context.appColors.dangerBg, borderRadius: BorderRadius.circular(22)),
                alignment: Alignment.center,
                child: const Text('🔑', style: TextStyle(fontSize: 38)),
              ),
              const SizedBox(height: 16),
              Text('No key for this model', style: AppText.medium(size: 22)),
              const SizedBox(height: 10),
              Text(
                'This model needs a $slug API key. Add one to start chatting — it takes about a minute.',
                textAlign: TextAlign.center,
                style: AppText.body(size: 14, color: context.appColors.textMuted, h: 1.5),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: PrimaryPillButton(
                  label: 'Add $slug key',
                  icon: Icons.add,
                  height: 52,
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/settings/keys/add?provider=$slug');
                  },
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SecondaryPillButton(
                  label: 'Switch model',
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.bg,
      drawer: const ByokDrawer(),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                _topBar(context),
                Expanded(child: _hero()),
                Composer(controller: _composer, onSend: _send),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Builder(
              builder: (c) => IconButton(
                    icon: Icon(Icons.menu, size: 26, color: context.appColors.textPrimary),
                    onPressed: () => Scaffold.of(c).openDrawer(),
                  )),
          Expanded(
            child: Center(
              child: Text('BYOK',
                  style: AppText.medium(size: 18, color: context.appColors.textPrimary)
                      .copyWith(letterSpacing: 0.5)),
            ),
          ),
          IconButton(
            icon: Icon(Icons.chat_bubble_outline, size: 24, color: context.appColors.textPrimary),
            onPressed: () {
              _composer.clear();
              FocusScope.of(context).unfocus();
            },
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, size: 24, color: context.appColors.textPrimary),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    final isLandscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isLandscape ? 24 : 36, vertical: 20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ByokLogo(size: isLandscape ? 64 : 84, radius: isLandscape ? 18 : 22, glyphSize: isLandscape ? 32 : 40),
          const SizedBox(height: 14),
          Text('How can I help?', style: AppText.medium(size: 22)),
          const SizedBox(height: 10),
          Text('Bring your own key. Pick a model. Chat.',
              style: AppText.body(size: 14, color: context.appColors.textPlaceholder)),
          const SizedBox(height: 28),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: isLandscape ? 4 : 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: isLandscape ? 2.0 : 2.4,
            children: [
              _Tile('Explain my code', delay: 100, onTap: () => _send('Explain this code for me: ')),
              _Tile('Summarise an article', delay: 200, onTap: () => _send('Summarise this article: ')),
              _Tile('Plan my week', delay: 300, onTap: () => _send('Help me plan my week.')),
              _Tile('Translate a phrase', delay: 400, onTap: () => _send('Translate this phrase to French: ')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final int delay;
  const _Tile(this.text, {required this.onTap, this.delay = 0});
  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Interval((delay / 600).clamp(0.0, 1.0), 1.0, curve: Curves.easeOut),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 15 * (1 - value)),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: onTap,
        child: CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(text, style: AppText.body(size: 13, color: context.appColors.textMuted)),
          ),
        ),
      ),
    );
  }
}
