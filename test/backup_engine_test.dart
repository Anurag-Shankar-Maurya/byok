import 'package:flutter_test/flutter_test.dart';
import 'package:byok/data/backup_engine.dart';

void main() {
  group('BackupEngine Encryption & Decryption Tests', () {
    const payload = '{"settings":{"themeMode":"dark","accentIndex":2},"chats":[]}';
    const password = 'SuperSecretPassword123!';

    test('should encrypt and decrypt payload successfully', () {
      final encrypted = BackupEngine.encrypt(payload, password);
      expect(encrypted, contains('version'));
      expect(encrypted, contains('salt'));
      expect(encrypted, contains('iv'));
      expect(encrypted, contains('ciphertext'));
      expect(encrypted, contains('checksum'));

      final decrypted = BackupEngine.decrypt(encrypted, password);
      expect(decrypted, equals(payload));
    });

    test('should throw exception on decryption with wrong password', () {
      final encrypted = BackupEngine.encrypt(payload, password);
      expect(
        () => BackupEngine.decrypt(encrypted, 'WrongPassword'),
        throwsA(isA<Exception>()),
      );
    });

    test('should throw exception on decryption of corrupted ciphertext', () {
      final encrypted = BackupEngine.encrypt(payload, password);
      final corrupted = encrypted.replaceFirst('"ciphertext":"', '"ciphertext":"corrupted_data_');
      
      expect(
        () => BackupEngine.decrypt(corrupted, password),
        throwsA(isA<Exception>()),
      );
    });
  });
}
