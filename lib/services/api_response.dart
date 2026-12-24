import 'dart:async';
import 'dart:convert';

import 'driver_auth_client.dart';
import 'financial_intents.dart';
import 'session_auth.dart';

import 'package:http/http.dart' as http;

Map<String, dynamic>? responseJson(http.Response response) {
  try {
    final data = jsonDecode(utf8.decode(response.bodyBytes));
    return data is Map<String, dynamic> ? data : null;
  } on FormatException {
    return null;
  }
}

String apiErrorMessage(http.Response response, String fallback) {
  final body = responseJson(response);
  final message = body?['message'] ?? body?['title'];
  if (message is String && message.trim().isNotEmpty) return message;
  return switch (response.statusCode) {
    401 => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
    403 => 'Bạn không có quyền thực hiện thao tác này.',
    429 => 'Bạn thao tác quá nhanh. Vui lòng thử lại sau ít phút.',
    _ => fallback,
  };
}

http.Response connectionFailure(Object error, {String? message}) {
  final timedOut = error is TimeoutException;
  final body = jsonEncode({
    'success': false,
    'code': timedOut ? 'connection_timeout' : 'connection_failed',
    'message':
        message ??
        (timedOut
            ? 'Máy chủ phản hồi quá chậm. Vui lòng thử lại.'
            : 'Không kết nối được máy chủ. Vui lòng kiểm tra mạng và thử lại.'),
  });
  return http.Response.bytes(
    utf8.encode(body),
    timedOut ? 504 : 503,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Future<http.Response> sendFinancialCommand(
  String method,
  Uri url,
  String token, {
  String? body,
  String? idempotencyKey,
  Duration timeout = const Duration(seconds: 20),
}) async {
  final client = DriverAuthClient();
  try {
    final response = await FinancialIntents.instance.send(
      token: SessionAuth.operationSession(token),
      method: method,
      url: url,
      body: body,
      initialKey: idempotencyKey,
      transport: (key) {
        final request = http.Request(method, url)
          ..headers.addAll({
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
            'Idempotency-Key': key,
            if (body != null) 'Content-Type': 'application/json',
          });
        if (body != null) request.body = body;
        return client
            .send(request)
            .then(http.Response.fromStream)
            .timeout(timeout);
      },
    );
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        !FinancialIntents.isFinal(response)) {
      return connectionFailure(
        StateError('Unrecognized financial response'),
        message:
            'Chưa xác nhận được kết quả. Vui lòng kiểm tra trạng thái trước khi thử lại.',
      );
    }
    return response;
  } catch (error) {
    return connectionFailure(
      error,
      message:
          'Chưa xác nhận được kết quả. Vui lòng kiểm tra trạng thái trước khi thử lại.',
    );
  } finally {
    client.close();
  }
}
