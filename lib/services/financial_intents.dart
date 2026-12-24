import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Stores a random retry key under a digest. The original body, account token
/// and payment/contact details are never persisted here. The API authorizes
/// the account independently; token claims are used only to partition retries.
class FinancialIntents {
  static final instance = FinancialIntents();
  static final _random = Random.secure();
  static Future<void> _writes = Future<void>.value();

  static String newKey() => List.generate(
    16,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  Future<http.Response> send({
    required String token,
    required String method,
    required Uri url,
    required String? body,
    required Future<http.Response> Function(String key) transport,
    String? initialKey,
  }) async {
    final digest = sha256.convert(
      utf8.encode(
        jsonEncode([_accountPartition(token), method, url.toString(), body]),
      ),
    );
    final slot = 'financial_retry_v1.$digest';
    final key = await _write(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final previous = prefs.getString(slot);
      if (previous != null) return previous;
      final next = initialKey ?? newKey();
      if (!await prefs.setString(slot, next)) {
        throw StateError('Không thể lưu mã gửi. Vui lòng thử lại.');
      }
      return next;
    });
    final response = await transport(key);
    if (isFinal(response)) {
      try {
        await _write(() async {
          final prefs = await SharedPreferences.getInstance();
          if (prefs.getString(slot) == key) await prefs.remove(slot);
        });
      } catch (_) {
        // The server result remains authoritative. A leftover key can only
        // replay that result, so keep it if the device cannot remove it.
      }
    }
    return response;
  }

  static bool isFinal(http.Response response) {
    final status = response.statusCode;
    if (status == 204) return true;
    Map? data;
    try {
      final parsed = jsonDecode(utf8.decode(response.bodyBytes));
      if (parsed is Map) data = parsed;
    } on FormatException {
      // An unreadable response is insufficient to clear an uncertain intent.
    }
    if (status >= 200 && status < 300) {
      if (data == null || data.isEmpty || data['success'] == false)
        return false;
      if (data.containsKey('data')) {
        final payload = data['data'];
        return payload is Map && payload.isNotEmpty;
      }
      return data['success'] == true ||
          (data['id'] is num && (data['id'] as num) > 0) ||
          (data['code'] is String && data['status'] != null);
    }
    if (status < 400 ||
        status >= 500 ||
        data == null ||
        status == 401 ||
        status == 408 ||
        status == 425 ||
        status == 429) {
      return false;
    }
    final code = data['code'];
    return code != 'operation_pending' &&
        code != 'operation_in_flight' &&
        code != 'idempotency_key_reused' &&
        code != 'session_restored_verify_result' &&
        code != 'session_renewed_not_replayed' &&
        (status != 409 || code is String);
  }

  static String _accountPartition(String token) {
    final parts = token.split('.');
    if (parts.length == 3) {
      try {
        final decoded = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
        );
        if (decoded is Map) {
          final id =
              decoded['nameid'] ??
              decoded['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'];
          if (int.tryParse('$id') case final int account when account > 0) {
            return 'account:$account';
          }
        }
      } on FormatException {
        // Older or opaque tokens remain scoped to the exact supplied token.
      }
    }
    return 'session:${sha256.convert(utf8.encode(token))}';
  }

  static Future<T> _write<T>(Future<T> Function() action) {
    final write = _writes.then((_) => action());
    _writes = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }
}
