import 'dart:convert';

import 'package:pbp_django_auth/pbp_django_auth.dart';

import '../../core/api_config.dart';

class AccountApi {
  const AccountApi(this._request);
  final CookieRequest _request;

  Future<Map<String, dynamic>> register(Map<String, String> fields) =>
      _post('/api/auth/register/', fields);

  Future<Map<String, dynamic>> updateProfile(Map<String, String> fields) =>
      _post('/api/auth/profile/', fields);

  Future<Map<String, dynamic>> requestReset(String username, String email) =>
      _post(
          '/api/auth/password/reset/', {'username': username, 'email': email});

  Future<Map<String, dynamic>> resetPassword(Map<String, String> fields) =>
      _post('/api/auth/password/reset/confirm/', fields);

  Future<Map<String, dynamic>> _post(
      String path, Map<String, String> fields) async {
    final response = await _request
        .postJson(ApiConfig.url(path), jsonEncode(fields))
        .timeout(const Duration(seconds: 18));
    if (response is Map<String, dynamic>) {
      if (response['status'] == true) return response;
      for (final entry in response.entries) {
        final value = entry.value;
        if (value is List && value.isNotEmpty) {
          throw AccountApiError(value.first.toString());
        }
        if ((entry.key == 'detail' || entry.key == 'message') &&
            value is String) {
          throw AccountApiError(value);
        }
      }
    }
    throw const AccountApiError('Permintaan belum berhasil. Coba lagi.');
  }
}

class AccountApiError implements Exception {
  const AccountApiError(this.message);
  final String message;
}

String accountError(Object error) => error is AccountApiError
    ? error.message
    : 'Tidak bisa menghubungi server. Periksa koneksi lalu coba lagi.';
