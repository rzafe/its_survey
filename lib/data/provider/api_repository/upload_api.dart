import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../../model/_model.dart';

class UploadApi {
  // ✅ set this to your new endpoint (PUT /upload/prepare)
  static const String prepareUploadEndpoint = 'transaction_post';

  static Future<Map<String, dynamic>> prepareUpload({
    required String baseUrl, // e.g. https://xxxxx.execute-api.../prod
    required String folder,
    required String filename,
    required String contentType,
  }) async {
    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final bucketName = dotenv.env['BUCKET_NAME'] ?? '';
    final apiKeyAWS = dotenv.env['API_KEY'] ?? '';

    final res = await http.put(
      Uri.parse('$baseUrl$prepareUploadEndpoint'),
      headers: {'Content-Type': 'application/json', 'x-api-key': apiKeyAWS},
      body: jsonEncode({
        "bucket_name": bucketName,
        "folder": folder,
        "filename": filename,
        "content_type": contentType,
        "use_uuid": true,
      }),
    );

    final data = jsonDecode(res.body);
    if (res.statusCode != 200 || data["status"] != true) {
      throw Exception(data["message"] ?? "Prepare upload failed");
    }
    return Map<String, dynamic>.from(data);
  }

  static Future<void> uploadToS3Presigned({
    required String uploadUrl,
    required File file,
    required String contentType,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    final bytes = await file.readAsBytes();
    final dio = Dio();

    try {
      final res = await dio.put<dynamic>(
        uploadUrl,
        data: bytes,
        options: Options(
          headers: {'Content-Type': contentType},
          responseType: ResponseType.plain,
          validateStatus: (_) => true,
        ),
        onSendProgress: onProgress,
      );

      final statusCode = res.statusCode ?? 0;
      if (statusCode != 200 && statusCode != 204) {
        throw Exception("S3 upload failed: $statusCode ${res.data ?? ''}");
      }
    } finally {
      dio.close(force: true);
    }
  }

  static Future<UploadResult> uploadFileAndGetUrl({
    required String baseUrl,
    required File file,
    required String folder,
    required String filename,
    required String contentType,
    void Function(int sentBytes, int totalBytes)? onProgress,
  }) async {
    final prep = await prepareUpload(
      baseUrl: baseUrl,
      folder: folder,
      filename: filename,
      contentType: contentType,
    );

    await uploadToS3Presigned(
      uploadUrl: prep["upload_url"],
      file: file,
      contentType: contentType,
      onProgress: onProgress,
    );

    return UploadResult(
      bucket: (prep["bucket"] ?? "").toString(),
      key: (prep["key"] ?? "").toString(),
      fileUrl: (prep["file_url"] ?? "").toString(),
    );
  }
}
