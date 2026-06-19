import 'package:flutter_test/flutter_test.dart';
import 'package:byok/core/token_counter.dart';

void main() {
  group('TokenCounter Tests', () {
    test('should count tokens using word-based heuristic', () {
      expect(TokenCounter.countTokens(''), equals(0));
      expect(TokenCounter.countTokens('hello'), equals(1)); // 1 word * 1.3 -> 1.3 rounded to 1
      expect(TokenCounter.countTokens('hello world'), equals(3)); // 2 words * 1.3 -> 2.6 rounded to 3
      expect(TokenCounter.countTokens('this is a test sentence.'), equals(7)); // 5 words * 1.3 -> 6.5 rounded to 7
    });

    test('should estimate cost for known models correctly', () {
      // GPT-4o input: $2.50/M, output: $10.00/M
      // 1,000,000 input tokens = $2.50
      // 1,000,000 output tokens = $10.00
      final costGpt4o = TokenCounter.estimateCost('openai:gpt-4o', 1000000, 1000000);
      expect(costGpt4o, closeTo(12.50, 0.001));

      // GPT-4o-mini input: $0.15/M, output: $0.60/M
      final costGpt4oMini = TokenCounter.estimateCost('openai:gpt-4o-mini', 1000000, 1000000);
      expect(costGpt4oMini, closeTo(0.75, 0.001));

      // Claude 3.5 Sonnet input: $3.00/M, output: $15.00/M
      final costSonnet = TokenCounter.estimateCost('anthropic:claude-3-5-sonnet', 1000000, 1000000);
      expect(costSonnet, closeTo(18.00, 0.001));

      // Gemini 1.5 Flash input: $0.075/M, output: $0.30/M
      final costFlash = TokenCounter.estimateCost('google:gemini-1.5-flash', 1000000, 1000000);
      expect(costFlash, closeTo(0.375, 0.001));
    });

    test('should fallback to default pricing for unknown models', () {
      // Default input: $1.00/M, output: $3.00/M
      final costUnknown = TokenCounter.estimateCost('unknown:fancy-model', 1000000, 1000000);
      expect(costUnknown, closeTo(4.00, 0.001));
    });
  });
}
