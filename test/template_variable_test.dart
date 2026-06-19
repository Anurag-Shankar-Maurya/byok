import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Template Variable Parser Tests', () {
    test('should extract variables correctly from placeholder tags', () {
      final prompt = 'Hello {{name}}, you are a {{profession}}. How is {{name}} doing?';
      final regex = RegExp(r'\{\{(\w+)\}\}');
      final matches = regex.allMatches(prompt);
      final variables = matches.map((m) => m.group(1)!).toSet().toList();

      expect(variables, equals(['name', 'profession']));
    });

    test('should substitute variables correctly', () {
      final prompt = 'Hello {{name}}, you are a {{profession}}.';
      final values = {'name': 'Alice', 'profession': 'developer'};
      
      var substituted = prompt;
      for (final entry in values.entries) {
        substituted = substituted.replaceAll('{{${entry.key}}}', entry.value);
      }

      expect(substituted, equals('Hello Alice, you are a developer.'));
    });
  });
}
