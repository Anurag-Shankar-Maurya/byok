import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/tokens.dart';
import '../../core/widgets.dart';
import '../../state/providers.dart';

class SystemPromptPage extends ConsumerStatefulWidget {
  const SystemPromptPage({super.key});
  @override
  ConsumerState<SystemPromptPage> createState() => _SystemPromptPageState();
}

class _SystemPromptPageState extends ConsumerState<SystemPromptPage> {
  late final TextEditingController _ctrl;

  static const _templates = [
    ('Engineer', 'Concise, code-first', 'You are a concise senior engineer. Default to runnable code.'),
    ('Tutor', 'Explain step by step', 'You are a patient tutor. Explain concepts in small steps with examples.'),
    ('Editor', 'Improve writing in place', 'You are an editor. Improve clarity and concision while keeping the author voice.'),
    ('Translator', 'Render in target language', 'You are a translator. Output only the translation. Preserve formatting.'),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: ref.read(settingsProvider).asData?.value.systemPrompt ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final s = ref.read(settingsProvider).asData?.value;
    if (s == null) return;
    await ref.read(settingsProvider.notifier).save(s.copyWith(systemPrompt: _ctrl.text));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System prompt saved')));
  }

  @override
  Widget build(BuildContext context) {
    final lines = _ctrl.text.split('\n').length;
    final chars = _ctrl.text.length;

    return Scaffold(
      backgroundColor: context.appColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              children: [
                const ScreenHeader(title: 'System prompt'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    children: [
                      Text('Sent at the start of every chat. Use it to set tone, persona, or constraints.',
                          style: AppText.body(size: 13, color: context.appColors.textMuted, h: 1.5)),
                      const SizedBox(height: 14),
                      CardBox(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _ctrl,
                          maxLines: 8,
                          style: AppText.mono(size: 13),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(border: InputBorder.none, isCollapsed: true),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        child: Row(
                          children: [
                            Text('Plain text · $lines lines', style: AppText.caption()),
                            const Spacer(),
                            Text('$chars / 4000', style: AppText.caption()),
                          ],
                        ),
                      ),
                      const SectionLabel('Templates'),
                      for (final t in _templates) ...[
                        CardBox(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(t.$1, style: AppText.medium(size: 14)),
                                    const SizedBox(height: 1),
                                    Text(t.$2, style: AppText.caption()),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  _ctrl.text = t.$3;
                                  setState(() {});
                                },
                                child: Text('Use', style: AppText.medium(size: 13, color: context.appColors.accent)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: PrimaryPillButton(label: 'Save', onTap: _save, height: 52),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
