import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

class FilePickerButton extends StatelessWidget {
  final void Function(File file) onPicked;

  const FilePickerButton({
    super.key,
    required this.onPicked,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.attach_file),
      label: const Text('Pick file'),
      onPressed: () async {
        try {
          FilePickerResult? result = await FilePicker.pickFiles(
            type: FileType.custom,
            allowedExtensions: ['txt', 'pdf', 'docx'],
            allowMultiple: false,
            withData: false,
            withReadStream: false,
          );

          if (result != null) {
            final filePath = result.files.single.path;
            if (filePath != null && filePath.isNotEmpty) {
              final file = File(filePath);
              if (file.existsSync()) {
                onPicked(file);
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('File not found')),
                  );
                }
              }
            }
          }
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Error picking file: $e')),
            );
          }
        }
      },
    );
  }
}