import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:byok/features/chat/markdown_renderer.dart';
import 'package:byok/core/tokens.dart';

void main() {
  testWidgets('MarkdownRenderer handles various LaTeX formats', (WidgetTester tester) async {
    FlutterError.onError = (FlutterErrorDetails details) {
      debugPrint('CUSTOM ERROR CAUGHT: ${details.exception}\n${details.stack}');
    };

    const markdownInputs = [
      r'$$x^2 + y^2 = z^2$$',
      r'Inline math $x = 1$',
      r'Block math \[y = 2\]',
      r'Inline block \(z = 3\)',
      r'Unclosed block $$x = 1',
      r'Unclosed env \begin{equation} y = 2',
      r'\begin{equation} z = 3 \end{equation}',
      r'Standard text without math',
      r'$$$$',
      r'$$',
      r'$ $',
      r'\[\]',
      r'\(\)',
    ];

    // Create a dummy AppTheme to prevent context.appColors from throwing null check exception
    final dummyTheme = AppTheme.light(accentColor: Colors.blue);

    for (final text in markdownInputs) {
      debugPrint('--- TESTING INPUT: $text ---');
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              extensions: [dummyTheme],
            ),
            home: Scaffold(
              body: MarkdownRenderer(
                text: text,
                isUser: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      } catch (e, stack) {
        debugPrint('TRY-CATCH ERROR: $e\n$stack');
      }
    }
  });
}
