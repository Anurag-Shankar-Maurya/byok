import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:pointycastle/export.dart' as pc;

class BackupEngine {
  static Uint8List _deriveKey(String password, Uint8List salt) {
    final pkcs = pc.PBKDF2KeyDerivator(pc.HMac(pc.SHA256Digest(), 64))
      ..init(pc.Pbkdf2Parameters(salt, 100000, 32)); // 100k iterations, 256-bit key
    return pkcs.process(Uint8List.fromList(utf8.encode(password)));
  }

  static Uint8List _generateRandomBytes(int length) {
    final rand = Random.secure();
    return Uint8List.fromList(List<int>.generate(length, (_) => rand.nextInt(256)));
  }

  static String encrypt(String jsonPayload, String password) {
    final salt = _generateRandomBytes(32);
    final ivBytes = _generateRandomBytes(12); // 12-byte IV is standard for GCM

    final derivedKey = _deriveKey(password, salt);
    final key = enc.Key(derivedKey);
    final iv = enc.IV(ivBytes);

    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final encrypted = encrypter.encrypt(jsonPayload, iv: iv);

    final checksum = sha256.convert(utf8.encode(jsonPayload)).toString();

    final envelope = {
      'version': 1,
      'salt': base64.encode(salt),
      'iv': base64.encode(ivBytes),
      'ciphertext': encrypted.base64,
      'checksum': checksum,
    };

    return jsonEncode(envelope);
  }

  static String decrypt(String encryptedEnvelope, String password) {
    final envelope = jsonDecode(encryptedEnvelope) as Map<String, dynamic>;
    if (envelope['version'] != 1) {
      throw Exception('Unsupported backup version: ${envelope['version']}');
    }

    final salt = base64.decode(envelope['salt'] as String);
    final ivBytes = base64.decode(envelope['iv'] as String);
    final ciphertext = envelope['ciphertext'] as String;
    final expectedChecksum = envelope['checksum'] as String;

    final derivedKey = _deriveKey(password, salt);
    final key = enc.Key(derivedKey);
    final iv = enc.IV(ivBytes);

    final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.gcm));
    final decrypted = encrypter.decrypt(enc.Encrypted.fromBase64(ciphertext), iv: iv);

    final checksum = sha256.convert(utf8.encode(decrypted)).toString();
    if (checksum != expectedChecksum) {
      throw Exception('Checksum mismatch! Decrypted data might be corrupted or password was incorrect.');
    }

    return decrypted;
  }
}
