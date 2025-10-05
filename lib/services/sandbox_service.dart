import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:saf_stream/saf_stream.dart';

class SandboxService {
  final SafStream _safStream = SafStream();

  /// Get the app's sandbox directory path
  Future<String> getSandboxPath() async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    return appDir.path;
  }

  /// Copy files from content URIs to the app's sandbox
  /// Returns a map with 'success' and 'failed' counts and 'copiedFiles' list
  Future<Map<String, dynamic>> copyFilesToSandbox(List<String> sourceUris) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final String sandboxPath = appDir.path;

    int ok = 0, fail = 0;
    List<String> copiedFiles = [];

    for (final srcUri in sourceUris) {
      try {
        // Extract filename from URI
        final name = srcUri.split('/').last.split('%2F').last;
        final destPath = '$sandboxPath/$name';

        // Read bytes from content URI using SAF stream
        final bytes = await _safStream.readFileBytes(srcUri);

        // Write to local file in sandbox
        final destFile = File(destPath);
        await destFile.writeAsBytes(bytes);

        copiedFiles.add(destPath);
        ok++;
      } catch (e) {
        fail++;
        print('Copy failed for $srcUri: $e');
      }
    }

    return {
      'success': ok,
      'failed': fail,
      'copiedFiles': copiedFiles,
    };
  }

  /// List all files in the sandbox
  Future<List<String>> listSandboxFiles() async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final List<FileSystemEntity> entities = await appDir.list().toList();
    return entities.whereType<File>().map((f) => f.path).toList();
  }

  /// Clear all files from the sandbox
  /// Returns the number of files deleted
  Future<int> clearSandbox() async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final List<FileSystemEntity> entities = await appDir.list().toList();

    int deleted = 0;
    for (final entity in entities) {
      if (entity is File) {
        await entity.delete();
        deleted++;
      }
    }

    return deleted;
  }

  /// Copy files from source to destination using SAF
  Future<Map<String, int>> copyFiles(
    List<String> sourceUris,
    String destTreeUri,
  ) async {
    int ok = 0, fail = 0;

    for (final src in sourceUris) {
      try {
        final name = src.split('/').last;
        final mime = _getMimeType(name);

        // Read bytes from source content URI
        final bytes = await _safStream.readFileBytes(src);
        // Write bytes to destination tree
        await _safStream.writeFileBytes(destTreeUri, name, mime, bytes);
        ok++;
      } catch (e) {
        fail++;
        print('Copy failed for $src: $e');
      }
    }

    return {'success': ok, 'failed': fail};
  }

  String _getMimeType(String filename) {
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';

    const mimeTypes = {
      'csv': 'text/csv',
      'txt': 'text/plain',
      'pdf': 'application/pdf',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'mp3': 'audio/mpeg',
      'mp4': 'video/mp4',
      'zip': 'application/zip',
    };

    return mimeTypes[ext] ?? 'application/octet-stream';
  }
}

