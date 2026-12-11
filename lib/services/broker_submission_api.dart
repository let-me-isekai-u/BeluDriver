import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/broker_submission.dart';
import 'api_response.dart';
import 'driver_auth_client.dart';

const _url = '$apiOrigin/api/v2/ride/broker-submissions';

class BrokerSubmissionAttempt {
  BrokerSubmissionAttempt(this.input);

  final BrokerSubmissionInput input;
  final String _key = createIdempotencyKey();

  Future<http.Response> submit(String accessToken) => sendFinancialCommand(
    'POST',
    Uri.parse(_url),
    accessToken,
    body: jsonEncode(input.toJson()),
    idempotencyKey: _key,
  );
}

class BrokerSubmissionApi {
  static Future<http.Response> list({
    required String accessToken,
    int page = 1,
  }) async {
    final client = DriverAuthClient();
    try {
      return await client.get(
        Uri.parse(
          _url,
        ).replace(queryParameters: {'page': '$page', 'pageSize': '20'}),
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Accept': 'application/json',
        },
      );
    } catch (error) {
      return connectionFailure(error);
    } finally {
      client.close();
    }
  }

  static Future<http.Response> cancel({
    required String accessToken,
    required int id,
  }) =>
      sendFinancialCommand('POST', Uri.parse('$_url/$id/cancel'), accessToken);
}
