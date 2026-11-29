import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands files to and from the person (share sheet, file picker) and gives the app's own
/// folders. Abstract so widget tests use a fake. Files are made on the device; only the person
/// chooses where they go, nothing is uploaded by the app.
abstract class FileHandoff {
  /// A folder for files about to be shared (cleared by the system).
  Future<Directory> shareDir();

  /// The app's private folder (kept), e.g. the safety copy before a restore.
  Future<Directory> privateDir();

  Future<void> share(File file, {required String mimeType, String? subject});

  /// A file the person picks, or null if they cancel.
  Future<String?> pickFile();
}

class PlatformFileHandoff implements FileHandoff {
  @override
  Future<Directory> shareDir() => getTemporaryDirectory();

  @override
  Future<Directory> privateDir() => getApplicationDocumentsDirectory();

  @override
  Future<void> share(File file, {required String mimeType, String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        subject: subject,
      ),
    );
  }

  @override
  Future<String?> pickFile() async {
    final files = await FilePicker.pickFiles(); // empty when cancelled
    return files.isEmpty ? null : files.first.path;
  }
}

final fileHandoffProvider = Provider<FileHandoff>((ref) => PlatformFileHandoff());
