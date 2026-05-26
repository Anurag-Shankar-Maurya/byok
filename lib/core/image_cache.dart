import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;

class PersistentImageCache {
  static final PersistentImageCache instance = PersistentImageCache._();
  PersistentImageCache._();

  Future<File?> getImageFile(String url) async {
    if (url.isEmpty) return null;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      // Generate a safe unique filename based on the URL
      final safeName = url.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      final file = File('${docsDir.path}/provider_logo_$safeName');

      if (await file.exists()) {
        final length = await file.length();
        if (length > 0) {
          return file;
        }
      }

      // Fetch from network and write to local storage
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        await file.writeAsBytes(response.bodyBytes);
        return file;
      }
    } catch (_) {
      // Gracefully return null on failure
    }
    return null;
  }
}
