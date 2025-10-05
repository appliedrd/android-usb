import 'package:flutter/services.dart';

class FileStorageService {
  static const platform = MethodChannel('usb_storage_channel');

  /// Write content to a file in app's internal storage
  /// Example: writeFile('profile/profile.txt', 'User profile data')
  Future<bool> writeFile(String relativePath, String content) async {
    try {
      await platform.invokeMethod('writeFile', {
        'path': relativePath,
        'content': content,
      });
      return true;
    } on PlatformException catch (e) {
      print('Error writing file: ${e.message}');
      return false;
    }
  }

  /// Read content from a file in app's internal storage
  /// Returns null if file doesn't exist
  Future<String?> readFile(String relativePath) async {
    try {
      final String content = await platform.invokeMethod('readFile', {
        'path': relativePath,
      });
      return content;
    } on PlatformException catch (e) {
      print('Error reading file: ${e.message}');
      return null;
    }
  }

  /// Write profile data to profile/profile.txt
  Future<bool> writeProfile(String profileData) async {
    return await writeFile('profile/profile.txt', profileData);
  }

  /// Read profile data from profile/profile.txt
  Future<String?> readProfile() async {
    return await readFile('profile/profile.txt');
  }

  // Example: Write profile with timestamp
  Future<bool> writeProfileExample() async {
    final timestamp = DateTime.now().toIso8601String();
    final profileData = '''
User Profile
============
Name: John Doe
Email: john.doe@example.com
Created: $timestamp
Settings:
  - Theme: Dark
  - Notifications: Enabled
  - Language: English
''';
    return await writeProfile(profileData);
  }

  // Example: Read and parse profile
  Future<Map<String, String>?> readProfileExample() async {
    final content = await readProfile();
    if (content == null) return null;

    // Simple parsing example - in real app you'd use JSON or proper parsing
    final lines = content.split('\n');
    final data = <String, String>{};

    for (final line in lines) {
      if (line.contains(':')) {
        final parts = line.split(':');
        if (parts.length >= 2) {
          final key = parts[0].trim();
          final value = parts.sublist(1).join(':').trim();
          data[key] = value;
        }
      }
    }

    return data;
  }
}
