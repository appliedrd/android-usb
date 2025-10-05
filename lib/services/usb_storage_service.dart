import 'package:flutter/services.dart';

class UsbStorageService {
  static const platform = MethodChannel('usb_storage_channel');

  /// Pick a directory using the native Android document picker
  /// Returns the tree URI as a string
  Future<String> pickDirectory() async {
    final String treeUriString = await platform.invokeMethod('pickDirectory');
    return treeUriString;
  }

  /// List all files recursively from the selected directory
  /// Returns a list of content:// URIs
  Future<List<String>> listFiles() async {
    final List<dynamic> files = await platform.invokeMethod('listFiles');
    return List<String>.from(files);
  }

  /// Get the current tree URI
  Future<String?> getTreeUri() async {
    final String? uri = await platform.invokeMethod('getTreeUri');
    return uri;
  }

  /// Check if a path matches the USB storage pattern
  bool isUsbStorage(String path) {
    final usbRegex = RegExp(r'[A-F0-9]{4}-[A-F0-9]{4}', caseSensitive: false);
    return usbRegex.hasMatch(path);
  }
}

