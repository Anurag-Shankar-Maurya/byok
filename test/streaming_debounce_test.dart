import 'dart:async';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Streaming Debounce Saves Logic Tests', () {
    test('should only upsert once if chunks arrive rapidly', () async {
      int upsertCount = 0;
      Timer? debounceSaveTimer;

      void onChunkReceived() {
        debounceSaveTimer?.cancel();
        debounceSaveTimer = Timer(const Duration(milliseconds: 300), () {
          upsertCount++;
        });
      }

      // Simulate 5 chunks arriving every 50ms
      for (int i = 0; i < 5; i++) {
        await Future.delayed(const Duration(milliseconds: 50));
        onChunkReceived();
      }

      // Verify that no save has occurred yet because the timer is reset
      expect(upsertCount, equals(0));

      // Wait for the 300ms timer to expire
      await Future.delayed(const Duration(milliseconds: 350));

      // It should have saved exactly once
      expect(upsertCount, equals(1));

      debounceSaveTimer?.cancel();
    });
  });
}
