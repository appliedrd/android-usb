import 'package:flutter/material.dart';

class FileListItem extends StatelessWidget {
  final String uri;
  final bool isSelected;
  final ValueChanged<bool?> onChanged;

  const FileListItem({
    super.key,
    required this.uri,
    required this.isSelected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final name = uri.split('/').last;

    return CheckboxListTile(
      value: isSelected,
      onChanged: onChanged,
      title: Text(
        name,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      subtitle: Text(
        uri,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      secondary: Icon(_getIconForFile(name)),
      dense: true,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }

  IconData _getIconForFile(String filename) {
    final ext = filename.contains('.')
        ? filename.split('.').last.toLowerCase()
        : '';

    switch (ext) {
      case 'mp3':
      case 'wav':
      case 'flac':
      case 'm4a':
        return Icons.audiotrack;
      case 'mp4':
      case 'avi':
      case 'mkv':
      case 'mov':
        return Icons.video_file;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'txt':
      case 'doc':
      case 'docx':
        return Icons.description;
      default:
        return Icons.insert_drive_file;
    }
  }
}

