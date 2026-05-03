import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../../../utilities/_utils.dart';
import '../../model/_model.dart';
import '../_provider.dart';

class _UploadFieldConfig {
  const _UploadFieldConfig({
    required this.key,
    required this.folder,
    required this.fallbackName,
  });

  final String key;
  final String folder;
  final String fallbackName;
}

/// ----------------------------------------------------------------------------
class _UploadTask {
  const _UploadTask({required this.field, required this.length});

  final _UploadFieldConfig field;
  final int length;
}

/// PostsRepo ------------------------------------------------------------------
class PostsRepo {
  static const double _uploadProgressWeight = 0.90;
  static const Duration _requestTimeout = Duration(minutes: 1);

  static const List<_UploadFieldConfig> _surveyUploadFields = [
    _UploadFieldConfig(
      key: 'capture_selfie_with_id',
      folder: 'survey/households',
      fallbackName: 'capture_selfie_with_id.jpg',
    ),
    _UploadFieldConfig(
      key: 'capture_id',
      folder: 'survey/households',
      fallbackName: 'capture_id.jpg',
    ),
    _UploadFieldConfig(
      key: 'capture_house',
      folder: 'survey/households',
      fallbackName: 'capture_house.jpg',
    ),
    _UploadFieldConfig(
      key: 'signature',
      folder: 'survey/households',
      fallbackName: 'signature.jpg',
    ),
  ];

  static const List<_UploadFieldConfig> _refuseUploadFields = [
    _UploadFieldConfig(
      key: 'capture_house',
      folder: 'survey/refuse',
      fallbackName: 'capture_house.jpg',
    ),
  ];

  static Future<File?> _resolveLocalFile(dynamic value) async {
    if (value is! String) return null;

    final path = value.trim();
    if (path.isEmpty ||
        path.startsWith('http://') ||
        path.startsWith('https://')) {
      return null;
    }

    final file = File(path);
    if (!await file.exists()) {
      return null;
    }

    return file;
  }

  static double _normalizeProgress(double value) {
    return value.clamp(0.0, 1.0).toDouble();
  }

  static Future<T> _withRequestTimeout<T>(Future<T> future) {
    return future.timeout(_requestTimeout);
  }

  static Future<void> _uploadPayloadFiles({
    required Map<String, dynamic> payload,
    required List<_UploadFieldConfig> fields,
    void Function(double progress)? onProgress,
  }) async
  {
    final List<_UploadTask> uploads = <_UploadTask>[];
    int totalBytes = 0;

    for (final field in fields) {
      final file = await _resolveLocalFile(payload[field.key]);
      if (file == null) continue;

      final int length = await file.length();
      uploads.add(_UploadTask(field: field, length: length));
      totalBytes += length;
    }

    if (uploads.isEmpty) {
      onProgress?.call(_uploadProgressWeight);
      return;
    }

    int uploadedBytes = 0;

    for (final upload in uploads) {
      payload[upload.field.key] =
          await FileUploadHelper.ensureUrl(
            value: payload[upload.field.key],
            baseUrl: baseURL,
            folder: upload.field.folder,
            fallbackName: upload.field.fallbackName,
            onProgress: (int sentBytes, int totalBytesForFile) {
              final int safeTotalForFile = totalBytesForFile > 0
                  ? totalBytesForFile
                  : upload.length;
              final int effectiveSentBytes = sentBytes < 0
                  ? 0
                  : sentBytes > safeTotalForFile
                  ? safeTotalForFile
                  : sentBytes;

              if (totalBytes <= 0) {
                onProgress?.call(_uploadProgressWeight);
                return;
              }

              final double progress =
                  ((uploadedBytes + effectiveSentBytes) / totalBytes) *
                  _uploadProgressWeight;

              onProgress?.call(
                _normalizeProgress(progress).clamp(0.0, _uploadProgressWeight),
              );
            },
          ) ??
          payload[upload.field.key];

      uploadedBytes += upload.length;

      if (totalBytes <= 0) {
        onProgress?.call(_uploadProgressWeight);
        continue;
      }

      final double progress =
          (uploadedBytes / totalBytes) * _uploadProgressWeight;
      onProgress?.call(
        _normalizeProgress(progress).clamp(0.0, _uploadProgressWeight),
      );
    }
  }

  /// --------------------------------------------------------------------------
  ///                             POST
  /// --------------------------------------------------------------------------
  static Future<APIResult> postLogin({
    required String username,
    required String pinCode,
  }) async
  {
    final client = http.Client();
    APIResult resultAPI;
    const String printName = 'postLogin';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseURL$baseURLSurveyPostAlt'),
      );

      request.fields['token'] = '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken';
      request.fields['username'] = username;
      request.fields['pin_code'] = pinCode;
      request.fields['db_name'] = dbName;
      request.fields['endpoint'] = 'login';

      request.headers['x-api-key'] = apiKeyAWS;

      final streamed = await _withRequestTimeout(request.send());
      final response = await _withRequestTimeout(
        http.Response.fromStream(streamed),
      );

      printDebug(response.body, title: printName);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        resultAPI = HTTPResponse().response(response);
        return resultAPI;
      } else {
        throw Exception('Failed to load post');
      }
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false, message: e.toString());
    } finally {
      client.close();
    }
  }

  static Future<APIResult> postSurveyProfiling({
    required Map<String, dynamic> formData,
    void Function(double progress)? onProgress,
  }) async
  {
    final client = http.Client();
    const String printName = 'postSurveyProfiling';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';

    try {
      final Map<String, dynamic> payload = Map<String, dynamic>.from(formData);
      onProgress?.call(0.05);

      await _uploadPayloadFiles(
        payload: payload,
        fields: _surveyUploadFields,
        onProgress: onProgress,
      );
      onProgress?.call(0.95);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseURL$baseURLSurveyPostAlt'),
      );

      request.fields['token'] = '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken';
      request.fields['form_data'] = jsonEncode(payload);
      request.fields['db_name'] = dbName;
      request.fields['endpoint'] = 'insert_survey_profiling';
      request.headers['x-api-key'] = apiKeyAWS;

      final streamed = await _withRequestTimeout(request.send());
      final response = await _withRequestTimeout(
        http.Response.fromStream(streamed),
      );
      onProgress?.call(1.0);

      printDebug(response.body, title: printName);

      final APIResult result = HTTPResponse().response(response);
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        result.status = false;
      }

      return result;
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false, message: e.toString());
    } finally {
      client.close();
    }
  }

  static Future<APIResult> postSubmitRefuseSurvey({
    required Map<String, dynamic> formData,
    void Function(double progress)? onProgress,
  }) async
  {
    final client = http.Client();
    const String printName = 'postSubmitRefuseSurvey';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';

    try {
      final Map<String, dynamic> payload = Map<String, dynamic>.from(formData);
      final prefs = SharedPreferencesHandler();

      payload['user_name'] = firstNonEmptyText([
        payload['user_name'],
        payload['username'],
        await prefs.readDataEncrypted('logged_user_name'),
      ]);
      payload['device_id'] = firstNonEmptyText([
        payload['device_id'],
        await resolveDeviceId(),
      ]);
      payload['device_name'] = firstNonEmptyText([
        payload['device_name'],
        await resolveDeviceName(),
      ]);

      onProgress?.call(0.05);

      await _uploadPayloadFiles(
        payload: payload,
        fields: _refuseUploadFields,
        onProgress: onProgress,
      );
      onProgress?.call(0.95);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseURL$baseURLSurveyPostAlt'),
      );

      request.fields['token'] = '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken';
      request.fields['form_data'] = jsonEncode(payload);
      request.fields['db_name'] = dbName;
      request.fields['endpoint'] = 'refuse_survey_submit';
      request.headers['x-api-key'] = apiKeyAWS;

      final streamed = await _withRequestTimeout(request.send());
      final response = await _withRequestTimeout(
        http.Response.fromStream(streamed),
      );
      onProgress?.call(1.0);

      printDebug(response.body, title: printName);

      final APIResult result = HTTPResponse().response(response);
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        result.status = false;
      }

      return result;
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false, message: e.toString());
    } finally {
      client.close();
    }
  }

  /// --------------------------------------------------------------------------
  ///                             FETCH
  /// --------------------------------------------------------------------------
  static Future<APIResult> fetchAppVersion({required String osType}) async {
    var client = http.Client();
    APIResult resultAPI;
    const String printName = 'fetchAppVersion';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';
    Map<String, String> header = {'x-api-key': apiKeyAWS};

    try {
      /// Construct the query parameters
      final queryParameters = {
        'token': '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken',
        'db_name': dbName,
        'endpoint': 'fetch_app_version_survey',
        'os_type': osType,
      };

      /// Construct the URI with query parameters
      final uri = Uri.parse(
        '$baseURL$baseURLTransactionGet',
      ).replace(queryParameters: queryParameters);

      var response = await _withRequestTimeout(
        client.get(uri, headers: header),
      );

      printDebug(response.body, title: printName);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        resultAPI = HTTPResponse().response(response);
        return resultAPI;
      } else {
        return APIResult(status: false);
      }
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false);
    } finally {
      client.close();
    }
  }

  static Future<APIResult> fetchAppMaintenance() async {
    var client = http.Client();
    APIResult resultAPI;
    const String printName = 'fetchAppMaintenance';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';
    Map<String, String> header = {'x-api-key': apiKeyAWS};

    try {
      /// Construct the query parameters
      final queryParameters = {
        'token': '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken',
        'db_name': dbName,
        'endpoint': 'fetch_app_maintenance_survey',
      };

      /// Construct the URI with query parameters
      final uri = Uri.parse(
        '$baseURL$baseURLTransactionGet',
      ).replace(queryParameters: queryParameters);

      var response = await _withRequestTimeout(
        client.get(uri, headers: header),
      );

      printDebug(response.body, title: printName);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        resultAPI = HTTPResponse().response(response);
        return resultAPI;
      } else {
        return APIResult(status: false);
      }
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false);
    } finally {
      client.close();
    }
  }

  static Future<APIResult> fetchSyncSurveyByUser({
    required String credentialId,
  }) async
  {
    var client = http.Client();
    APIResult resultAPI;
    const String printName = 'fetchSyncSurveyByUser';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';
    Map<String, String> header = {'x-api-key': apiKeyAWS};

    try {
      /// Construct the query parameters
      final queryParameters = {
        'token': '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken',
        'db_name': dbName,
        'endpoint': 'fetch_sync_survey_by_user',
        'credential_id': credentialId,
      };

      /// Construct the URI with query parameters
      final uri = Uri.parse(
        '$baseURL$baseURLTransactionGet',
      ).replace(queryParameters: queryParameters);

      var response = await _withRequestTimeout(
        client.get(uri, headers: header),
      );

      printDebug(response.body, title: printName);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        resultAPI = HTTPResponse().response(response);
        return resultAPI;
      } else {
        return APIResult(status: false);
      }
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false);
    } finally {
      client.close();
    }
  }

  static Future<APIResult> fetchSyncRefuseByUser({
    required String credentialId,
  }) async
  {
    var client = http.Client();
    APIResult resultAPI;
    const String printName = 'fetchSyncRefuseByUser';

    if (!dotenv.isInitialized) {
      await dotenv.load(fileName: ".env");
    }

    final String dbName = dotenv.env['DB_NAME'] ?? defaultDBName;
    final String localToken = dotenv.env['LOCAL_TOKEN'] ?? '';
    final String apiKeyAWS = dotenv.env['API_KEY'] ?? '';
    Map<String, String> header = {'x-api-key': apiKeyAWS};

    try {
      /// Construct the query parameters
      final queryParameters = {
        'token': '${encryptMd5(value: DateTime.now().toString()).characters.take(13)}$localToken',
        'db_name': dbName,
        'endpoint': 'fetch_sync_refuse_by_user',
        'credential_id': credentialId,
      };

      /// Construct the URI with query parameters
      final uri = Uri.parse(
        '$baseURL$baseURLTransactionGet',
      ).replace(queryParameters: queryParameters);

      var response = await _withRequestTimeout(
        client.get(uri, headers: header),
      );

      printDebug(response.body, title: printName);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        resultAPI = HTTPResponse().response(response);
        return resultAPI;
      } else {
        return APIResult(status: false);
      }
    } catch (e) {
      printDebug(e.toString(), title: printName);
      return APIResult(status: false);
    } finally {
      client.close();
    }
  }
}
