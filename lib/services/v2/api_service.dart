// Tài liệu cho file api này:
// https://docs.google.com/document/d/1MD5Tx42I-CpFgTNwrrwUhB8FsdQFhiiqAN_Xy0kUfAc/edit?tab=t.d9q2g56xpd8j
import 'dart:convert';
import '../driver_auth_client.dart';
import '../api_response.dart';
import '../api_service.dart' as current;
import 'package:beludriver_app/models/broker_ride_models.dart';
import 'package:beludriver_app/models/driver_onboarding_status_dto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../config/api_config.dart';

class ApiService {
  static final http.Client _http = DriverAuthClient();
  static dynamic safeDecode(String? body) {
    if (body == null || body.isEmpty) return {};

    try {
      return jsonDecode(body);
    } catch (e) {
      debugPrint("Không đọc được phản hồi JSON từ máy chủ.");
      return {};
    }
  }

  // -----------------------------------------------------------
  // BASE URL CHUẨN
  // -----------------------------------------------------------
  static const String _baseUrl = "$apiOrigin/api/accountdriverapi";

  // Default headers
  static Map<String, String> _defaultHeaders() => {
    "Accept": "application/json",
    "Content-Type": "application/json",
  };

  // Auth headers
  static Map<String, String> _authHeaders(String accessToken) => {
    "Accept": "application/json",
    "Authorization": "Bearer $accessToken",
  };

  // Lỗi fallback
  static http.Response _errorResponse(Object e) => connectionFailure(e);

  // -----------------------------------------------------------
  // 1️⃣ LOGIN
  // -----------------------------------------------------------
  static Future<http.Response> driverLogin({
    required String phone,
    required String password,
    required String deviceToken,
  }) async {
    final url = Uri.parse("$_baseUrl/driver/login");

    try {
      final body = jsonEncode({
        "phone": phone,
        "password": password,
        "deviceToken": deviceToken,
      });

      return await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // -----------------------------------------------------------
  // 2️⃣ LOGOUT
  // -----------------------------------------------------------
  static Future<http.Response> Driverlogout(String accessToken) =>
      current.ApiService.Driverlogout(accessToken);

  // -----------------------------------------------------------
  // 3️⃣ ĐĂNG KÝ (FORM-DATA + FILE)
  // -----------------------------------------------------------
  static int _registerDebugSequence = 0;

  static String _registrationDebugBody(
    http.Response response,
    List<String> privateValues,
  ) {
    final body = responseJson(response);
    if (body == null) return '[Non-JSON response; body omitted]';
    final sensitiveKey = RegExp(
      r'password|token|secret|authorization|cookie|email|phone|name|license|otp|challenge',
      caseSensitive: false,
    );
    final secrets = [...privateValues];
    void collectSecrets(dynamic value) {
      if (value is Map) {
        for (final entry in value.entries) {
          if (sensitiveKey.hasMatch(entry.key.toString()) &&
              entry.value is String) {
            secrets.add(entry.value as String);
          } else {
            collectSecrets(entry.value);
          }
        }
      } else if (value is List) {
        for (final item in value) {
          collectSecrets(item);
        }
      }
    }

    collectSecrets(body);

    // Only log diagnostic fields, never account data or returned credentials.
    final diagnostics = <String, dynamic>{
      for (final key in [
        'success',
        'status',
        'code',
        'message',
        'title',
        'errors',
        'traceId',
      ])
        if (body.containsKey(key)) key: body[key],
    };
    dynamic redact(dynamic value) {
      if (value is Map) {
        return value.map(
          (key, item) => MapEntry(
            key.toString(),
            sensitiveKey.hasMatch(key.toString()) ? '[REDACTED]' : redact(item),
          ),
        );
      }
      if (value is List) return value.map(redact).toList();
      if (value is! String) return value;
      var text = value;
      for (final privateValue in secrets.where((item) => item.isNotEmpty)) {
        text = text.replaceAll(privateValue, '[REDACTED]');
      }
      return text
          .replaceAll(RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+'), '[EMAIL]')
          .replaceAll(RegExp(r'\b\d[\d\s().-]{8,}\d\b'), '[PHONE]')
          .replaceAll(
            RegExp(r'Bearer\s+\S+', caseSensitive: false),
            'Bearer [REDACTED]',
          );
    }

    final text = jsonEncode(redact(diagnostics));
    return text.length > 6000 ? '${text.substring(0, 6000)} [TRUNCATED]' : text;
  }

  static Future<http.Response> requestRegistrationChallenge({
    required String email,
    required String phone,
  }) async {
    final url = Uri.parse('$apiOrigin/api/identity/challenges');
    final stopwatch = Stopwatch()..start();
    if (kDebugMode) {
      debugPrint(
        '[REGISTER_CHALLENGE] REQUEST POST $url ownerType=2 purpose=register '
        'emailPresent=${email.isNotEmpty} phonePresent=${phone.isNotEmpty}',
      );
    }
    try {
      final response = await _http
          .post(
            url,
            headers: _defaultHeaders(),
            body: jsonEncode({
              'ownerType': 2,
              'purpose': 'register',
              'channel': 'sms',
              'email': email,
              'phone': phone,
            }),
          )
          .timeout(const Duration(seconds: 30));
      if (kDebugMode) {
        final challenge = responseJson(response)?['challengeId'];
        debugPrint(
          '[REGISTER_CHALLENGE] RESPONSE status=${response.statusCode} '
          'elapsedMs=${stopwatch.elapsedMilliseconds} '
          'diagnostics=${_registrationDebugBody(response, [email, phone, if (challenge is String) challenge])}',
        );
      }
      return response;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[REGISTER_CHALLENGE] ERROR type=${error.runtimeType}');
      }
      return _errorResponse(error);
    } finally {
      stopwatch.stop();
    }
  }

  static Future<http.Response> driverRegister({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required String licenseNumber,
    required int region,
    required String challengeId,
    required String otp,
    String? referredByCode,
  }) async {
    final url = Uri.parse("$_baseUrl/driver-register-ver2");
    final referralCode = referredByCode?.trim() ?? '';
    final stopwatch = Stopwatch()..start();
    final logTag = kDebugMode
        ? '[REGISTER_API #${++_registerDebugSequence}]'
        : '';

    try {
      final request = http.MultipartRequest("POST", url);

      request.fields["fullName"] = fullName;
      request.fields["phone"] = phone;
      request.fields["email"] = email;
      request.fields["password"] = password;
      request.fields["licenseNumber"] = licenseNumber;
      request.fields["region"] = region.toString();
      request.fields["challengeId"] = challengeId;
      request.fields["otp"] = otp;
      if (referralCode.isNotEmpty) {
        request.fields["referredByCode"] = referralCode;
      }

      if (kDebugMode) {
        debugPrint('$logTag REQUEST POST $url');
        debugPrint(
          '$logTag multipart fields=${jsonEncode({for (final entry in request.fields.entries) entry.key: entry.key == 'region' ? entry.value : '[REDACTED; present=${entry.value.isNotEmpty}]'})} files=${request.files.length}',
        );
      }

      final response = await _http
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 30));
      if (kDebugMode) {
        debugPrint(
          '$logTag RESPONSE status=${response.statusCode} elapsedMs=${stopwatch.elapsedMilliseconds} bytes=${response.bodyBytes.length} contentType=${response.headers['content-type']}',
        );
        debugPrint(
          '$logTag diagnostics=${_registrationDebugBody(response, [password, email, phone, fullName, licenseNumber, challengeId, otp, referralCode])}',
        );
      }
      return response;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint(
          '$logTag ERROR type=${e.runtimeType} elapsedMs=${stopwatch.elapsedMilliseconds} fallbackStatus=503/504',
        );
        debugPrintStack(label: '$logTag stack', stackTrace: stackTrace);
      }
      return _errorResponse(e);
    } finally {
      stopwatch.stop();
    }
  }

  // -----------------------------------------------------------
  // 4️⃣ REFRESH TOKEN
  // -----------------------------------------------------------
  static Future<http.Response> refreshToken({required String refreshToken}) =>
      current.ApiService.refreshToken(refreshToken: refreshToken);

  // -----------------------------------------------------------
  // 5️⃣ UPDATE PROFILE (PUT – FORM-DATA)
  // -----------------------------------------------------------
  static Future<http.Response> updateProfile({
    required String accessToken,
    required String fullName,
    required String email,
    required String licenseNumber,
    String? avatarFilePath, // optional
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/accountdriverapi/driver-update-profile",
    );

    try {
      final request = http.MultipartRequest("PUT", url);

      request.headers["Authorization"] = "Bearer $accessToken";
      request.headers["Accept"] = "application/json";

      request.fields["fullName"] = fullName;
      request.fields["email"] = email;
      request.fields["licenseNumber"] = licenseNumber;

      if (avatarFilePath != null) {
        request.files.add(
          await http.MultipartFile.fromPath("avatar", avatarFilePath),
        );
      }

      final responseStream = await _http.send(request);
      return await http.Response.fromStream(responseStream);
    } catch (e) {
      return _errorResponse(e);
    }
  }

  //Gửi OTP khi quên mật khẩu
  static Future<http.Response> sendForgotPasswordOtp({required String phone}) =>
      current.ApiService.sendForgotPasswordOtp(phone: phone);

  //Nhập mật khẩu mới khi quên
  static Future<http.Response> resetPassword({
    required String phone,
    required String challengeId,
    required String otp,
    required String newPassword,
  }) => current.ApiService.resetPassword(
    phone: phone,
    challengeId: challengeId,
    otp: otp,
    newPassword: newPassword,
  );

  //Lấy profile tài xế
  static Future<http.Response> getDriverProfile({
    required String accessToken,
  }) => current.ApiService.getDriverProfile(accessToken: accessToken);

  // Đổi mật khẩu
  static Future<http.Response> changePassword({
    required String accessToken,
    required String oldPassword,
    required String newPassword,
  }) => current.ApiService.changePassword(
    accessToken: accessToken,
    oldPassword: oldPassword,
    newPassword: newPassword,
  );

  //Xoá tài khoản
  static Future<http.Response> deleteAccount({required String accessToken}) =>
      current.ApiService.deleteAccount(accessToken: accessToken);

  //Nạp tiền vào ví tài xế
  static Future<http.Response> depositWallet({
    required String accessToken,
    required double amount,
    required String content,
  }) => current.ApiService.depositWallet(
    accessToken: accessToken,
    amount: amount,
    content: content,
  );

  //lấy danh sách đơn chưa có tài xế nhận
  static Future<http.Response> getRemindedRides({
    required String accessToken,
    required String batch,
  }) => current.ApiService.getRemindedRides(accessToken: accessToken, batch: batch);

  static Future<http.Response> getWaitingRidesPaged({
    required String accessToken,
    required int page,
    int pageSize = 20,
  }) => current.ApiService.getWaitingRidesPaged(
    accessToken: accessToken,
    page: page,
    pageSize: pageSize,
  );

  //lấy danh sách chuyến xe mà tài xế đang dùng app đã nhận
  static Future<http.Response> getAcceptedRides({
    required String accessToken,
  }) => current.ApiService.getAcceptedRides(accessToken: accessToken);

  //xác nhận đơn của tài xế POST
  // xác nhận đơn của tài xế POST
  static Future<http.Response> acceptRide({
    required String accessToken,
    required int id, // id của đơn
    required int rideSource, // 1 = hệ thống, 2 = đơn đẩy tài xế
  }) {
    return sendFinancialCommand(
      'POST',
      Uri.parse("$apiOrigin/api/rideapi/accept/$id/$rideSource"),
      accessToken,
    );
  }

  //lịch sử thay đổi số dư ví của tài xế GET
  static Future<http.Response> getWalletHistory({
    required String accessToken,
  }) => current.ApiService.getWalletHistory(accessToken: accessToken);

  //lấy tỉnh để lọc đơn
  static Future<List<dynamic>> getProvinces() async {
    final url = Uri.parse("$apiOrigin/api/provinceapi/active");

    try {
      final response = await _http
          .get(url)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data;
        }
      }

      if (kDebugMode)
        debugPrint(
          "⚠️ getProvinces(): Unexpected response ${response.statusCode}",
        );
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint("🔥 getProvinces() ERROR: ${e.runtimeType}");
      return [];
    }
  }

  //Lấy huyện theo tỉnh
  static Future<List<dynamic>> getDistricts({required int provinceId}) async {
    final url = Uri.parse("$apiOrigin/api/provinceapi/district/$provinceId");

    try {
      final response = await _http
          .get(url)
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List) {
          return data;
        }
      }

      if (kDebugMode)
        debugPrint(
          "⚠️ getDistricts: Unexpected response ${response.statusCode}",
        );
      return [];
    } catch (e) {
      if (kDebugMode) debugPrint("🔥 getDistricts() ERROR: ${e.runtimeType}");
      return [];
    }
  }

  static Future<http.Response> autocompleteTrackAsia({
    required String input,
    String? location,
    int size = 5,
  }) async {
    final url = Uri.parse("$apiOrigin/api/track-asia/autocomplete").replace(
      queryParameters: {
        "input": input,
        "size": size.toString(),
        if (location != null && location.trim().isNotEmpty)
          "location": location.trim(),
      },
    );

    try {
      return await _http
          .get(url, headers: {"Accept": "application/json"})
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  static Future<http.Response> getTrackAsiaPlaceDetail({
    required String placeId,
  }) => current.ApiService.getTrackAsiaPlaceDetail(placeId: placeId);

  static Future<http.Response> resolveRoutePreview({
    required String fromPlaceId,
    required String toPlaceId,
    required int type,
    required String pickupTime,
    required int paymentMethod,
    required int quantity,
  }) async {
    final url = Uri.parse("$apiOrigin/api/v2/address/resolve-route");

    try {
      final body = jsonEncode({
        "fromPlaceId": fromPlaceId,
        "toPlaceId": toPlaceId,
        "type": type,
        "pickupTime": pickupTime,
        "paymentMethod": paymentMethod,
        "quantity": BrokerRideType.normalizeQuantity(
          type: type,
          quantity: quantity,
        ),
      });

      final res = await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 30));

      debugPrint("⬅️ [resolveRoutePreview] status: ${res.statusCode}");

      return res;
    } catch (e) {
      return _errorResponse(e);
    }
  }

  //Lấy chi tiết chuyến xe
  static Future<http.Response> getRideDetail({
    required String accessToken,
    required int rideId,
    required int rideSource, //
  }) => current.ApiService.getRideDetail(
    accessToken: accessToken,
    rideId: rideId,
    rideSource: rideSource,
  );

  // Bắt đầu chuyến đi
  static Future<http.Response> startRide({
    required String accessToken,
    required int rideId,
    required int rideSource,
  }) => current.ApiService.startRide(
    accessToken: accessToken,
    rideId: rideId,
    rideSource: rideSource,
  );

  // Hoàn thành chuyến đi
  static Future<http.Response> completeRide({
    required String accessToken,
    required int rideId,
    required int rideSource,
  }) => current.ApiService.completeRide(
    accessToken: accessToken,
    rideId: rideId,
    rideSource: rideSource,
  );

  // Lấy danh sách chuyến đang đi (status = 3)
  static Future<http.Response> getProcessingRides({
    required String accessToken,
  }) => current.ApiService.getProcessingRides(accessToken: accessToken);

  // Lấy lịch sử chuyến xe (status = 4, 5)
  static Future<http.Response> getRideHistory({required String accessToken}) =>
      current.ApiService.getRideHistory(accessToken: accessToken);

  //tạo yêu cầu rút tiền
  static Future<http.Response> createWithdrawal({
    required String accessToken,
    required int amount,
    required String bankCode,
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) {
    final body = jsonEncode({
      "amount": amount,
      "bankCode": bankCode,
      "bankName": bankName,
      "accountNumber": accountNumber,
      "accountName": accountName,
    });
    return sendFinancialCommand(
      'POST',
      Uri.parse("$apiOrigin/api/withdrawalapi/create"),
      accessToken,
      body: body,
    );
  }

  // Lấy danh sách yêu cầu rút tiền của tài xế
  static Future<http.Response> getWithdrawalHistory({
    required String accessToken,
  }) => current.ApiService.getWithdrawalHistory(accessToken: accessToken);

  //Lấy danh sách ngân hàng
  static Future<http.Response> getBanks() => current.ApiService.getBanks();

  static Future<http.Response> searchRideByFromDistrict({
    required String accessToken,
    required int fromDistrictId,
  }) => current.ApiService.searchRideByFromDistrict(
    accessToken: accessToken,
    fromDistrictId: fromDistrictId,
  );

  // 19.5 Lấy số đơn của các tỉnh
  static Future<http.Response> getRideCountByProvince({
    required String accessToken,
  }) => current.ApiService.getRideCountByProvince(accessToken: accessToken);

  static Future<http.Response> getRideCountByDistrict({
    required String accessToken,
    required int provinceId,
  }) => current.ApiService.getRideCountByDistrict(
    accessToken: accessToken,
    provinceId: provinceId,
  );

  // API #23.5: Tạo đơn / Đẩy đơn
  // POST $apiOrigin/api/v2/ride/create-broker
  // Bearer Token: Access Token
  static Future<http.Response> createBrokerRide({
    required String accessToken,
    required String fromPlaceId,
    required String toPlaceId,
    required int type,
    required String customerName,
    required String customerPhone,
    required int quantity,
    required String pickupTime,
    required num offerPrice,
    required num creatorEarn,
    String note = "",
    int? groupId,
  }) async {
    final url = Uri.parse("$apiOrigin/api/v2/ride/create-broker");

    try {
      final normalizedQuantity = BrokerRideType.normalizeQuantity(
        type: type,
        quantity: quantity,
      );
      final payload = {
        "fromPlaceId": fromPlaceId,
        "toPlaceId": toPlaceId,
        "type": type,
        "customerName": customerName,
        "customerPhone": customerPhone,
        "quantity": normalizedQuantity,
        "pickupTime": pickupTime,
        "offerPrice": offerPrice,
        "creatorEarn": creatorEarn,
        "note": note,
        if (groupId != null) "groupId": groupId,
      };

      final body = jsonEncode(payload);

      return await sendFinancialCommand(
        'POST',
        url,
        accessToken,
        body: body,
        timeout: const Duration(seconds: 30),
      );
    } catch (e) {
      debugPrint('[createBrokerRide] Error type=${e.runtimeType}');
      return _errorResponse(e);
    }
  }

  // API #24: Lấy danh sách các chuyến đã đẩy lên (status = 1,2,3)
  // GET $apiOrigin/api/rideapi/ride-broker
  // Bearer Token: Access Token
  static Future<http.Response> getBrokerRides({required String accessToken}) =>
      current.ApiService.getBrokerRides(accessToken: accessToken);

  ///huỷ chuyển đã bắn (API 25)
  static Future<http.Response> cancelBrokerRide({
    required String accessToken,
    required int rideId,
  }) {
    return sendFinancialCommand(
      'PUT',
      Uri.parse("$apiOrigin/api/rideapi/cancel-broker/$rideId"),
      accessToken,
    );
  }

  // -----------------------------------------------------------
  // GET ONBOARDING STATUS
  // -----------------------------------------------------------
  static Future<DriverOnboardingStatusDto?> getOnboardingStatus(
    String accessToken,
  ) async {
    try {
      final url = Uri.parse("$_baseUrl/onboarding-status");

      final response = await _http.get(url, headers: _authHeaders(accessToken));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return DriverOnboardingStatusDto.fromJson(data);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  // 4.1. API tạo yêu cầu nạp tiền theo worker
  static Future<http.Response> createDepositRequest({
    required String accessToken,
    required int amount,
  }) => current.ApiService.createDepositRequest(
    accessToken: accessToken,
    amount: amount,
  );

  // 4.2. API hủy yêu cầu nạp tiền
  static Future<http.Response> cancelDepositRequest({
    required String accessToken,
    required int depositId,
  }) => current.ApiService.cancelDepositRequest(
    accessToken: accessToken,
    depositId: depositId,
  );
}
