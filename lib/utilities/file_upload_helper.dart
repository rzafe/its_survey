import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../data/provider/api_repository/_api.dart';

class FileUploadHelper {
  static bool _isUrl(String? v) =>
      v != null && (v.startsWith('http://') || v.startsWith('https://'));

  static bool _isLocalPath(String? v) =>
      v != null &&
      v.trim().isNotEmpty &&
      !_isUrl(v) &&
      (v.startsWith('/') || v.contains(r':\'));

  static String _guessContentType(String path) {
    final p = path.toLowerCase();
    if (p.endsWith('.png')) return 'image/png';
    if (p.endsWith('.jpg') || p.endsWith('.jpeg')) return 'image/jpeg';
    if (p.endsWith('.webp')) return 'image/webp';
    return 'application/octet-stream';
  }

  static String _filenameFromPath(String path, String fallback) {
    try {
      final name = path.split(Platform.pathSeparator).last;
      return name.isNotEmpty ? name : fallback;
    } catch (_) {
      return fallback;
    }
  }

  /// ✅ Converts a local file path into a public URL using S3 presigned upload
  /// - If value is already a URL → returns it
  /// - If value is a local file path → uploads and returns URL
  /// - Otherwise → returns null
  static Future<String?> ensureUrl({
    required dynamic value,
    required String baseUrl,
    required String folder,
    required String fallbackName,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    if (value == null) return null;

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    if (value is String && _isUrl(value.trim())) {
      return value.trim();
    }

    if (value is String && _isLocalPath(value.trim())) {
      final path = value.trim();
      final file = File(path);
      if (!await file.exists()) return null;

      final uploaded = await UploadApi.uploadFileAndGetUrl(
        baseUrl: baseUrl,
        file: file,
        folder: folder,
        filename: _filenameFromPath(path, fallbackName),
        contentType: _guessContentType(path),
        onProgress: onProgress,
      );

      return uploaded.fileUrl;
    }

    return null;
  }
}
