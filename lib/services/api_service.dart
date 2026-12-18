// Tài liệu cho file api này:
// https://docs.google.com/document/d/1MD5Tx42I-CpFgTNwrrwUhB8FsdQFhiiqAN_Xy0kUfAc/edit?tab=t.d9q2g56xpd8j
import 'dart:convert';
import 'driver_auth_client.dart';
import 'api_response.dart';
import 'package:beludriver_app/models/broker_ride_models.dart';
import 'package:beludriver_app/models/driver_onboarding_status_dto.dart';
import 'package:beludriver_app/models/location_models.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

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
  static http.Response _errorResponse(Object e, {String? message}) =>
      connectionFailure(e, message: message);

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
      return _errorResponse(
        e,
        message:
            "Không kết nối được máy chủ. Vui lòng kiểm tra mạng và thử lại.",
      );
    }
  }

  // -----------------------------------------------------------
  // 2️⃣ LOGOUT
  // -----------------------------------------------------------
  static Future<http.Response> Driverlogout(String accessToken) async {
    final url = Uri.parse("$apiOrigin/api/accountdriverapi/logout");

    try {
      return await _http
          .post(url, headers: _authHeaders(accessToken))
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // -----------------------------------------------------------
  // 3️⃣ ĐĂNG KÝ (FORM-DATA + FILE)
  // -----------------------------------------------------------
  static Future<http.Response> driverRegister({
    required String fullName,
    required String phone,
    required String email,
    required String password,
    required String licenseNumber,
  }) async {
    final url = Uri.parse("$_baseUrl/driver-register");

    try {
      final request = http.MultipartRequest("POST", url);

      request.fields["fullName"] = fullName;
      request.fields["phone"] = phone;
      request.fields["email"] = email;
      request.fields["password"] = password;
      request.fields["licenseNumber"] = licenseNumber;

      final resStream = await _http.send(request);
      return await http.Response.fromStream(resStream);
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // -----------------------------------------------------------
  // 4️⃣ REFRESH TOKEN
  // -----------------------------------------------------------
  static Future<http.Response> refreshToken({
    required String refreshToken,
  }) async {
    final url = Uri.parse("$_baseUrl/refresh-token");

    try {
      final body = jsonEncode({"refreshToken": refreshToken});

      return await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // -----------------------------------------------------------
  // 5️⃣ UPDATE PROFILE (PUT – FORM-DATA)
  // -----------------------------------------------------------
  static Future<String> requestEmailChangeCode({
    required String accessToken,
    required String email,
  }) async {
    final response = await _http
        .post(
          Uri.parse('$_baseUrl/profile/email/verification'),
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'email': email}),
        )
        .timeout(const Duration(seconds: 15));
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final id = body is Map ? body['challengeId'] : null;
    if (response.statusCode == 200 && id is String && id.isNotEmpty) return id;
    final message = body is Map ? body['message'] : null;
    throw FormatException(
      message is String ? message : 'Không gửi được mã SMS.',
    );
  }

  static Future<http.Response> updateProfile({
    required String accessToken,
    required String fullName,
    required String email,
    required String licenseNumber,
    String? challengeId,
    String? otp,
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
      if (challengeId != null && otp != null) {
        request.fields["challengeId"] = challengeId;
        request.fields["otp"] = otp;
      }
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
  static Future<http.Response> sendForgotPasswordOtp({
    required String phone,
  }) async {
    final url = Uri.parse("$apiOrigin/api/accountdriverapi/forgot-password");

    try {
      final body = jsonEncode({"phone": phone});

      return await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  //Nhập mật khẩu mới khi quên
  static Future<http.Response> resetPassword({
    required String phone,
    required String challengeId,
    required String otp,
    required String newPassword,
  }) async {
    final url = Uri.parse("$apiOrigin/api/accountdriverapi/reset-password");

    try {
      final body = jsonEncode({
        "phone": phone,
        "challengeId": challengeId,
        "otp": otp,
        "newPassword": newPassword,
      });

      return await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  //Lấy profile tài xế
  static Future<http.Response> getDriverProfile({
    required String accessToken,
  }) async {
    final url = Uri.parse("$_baseUrl/profile");

    try {
      return await _http
          .get(url, headers: _authHeaders(accessToken))
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // Đổi mật khẩu
  static Future<http.Response> changePassword({
    required String accessToken,
    required String oldPassword,
    required String newPassword,
  }) async {
    final url = Uri.parse("$apiOrigin/api/accountdriverapi/change-password");

    print("🔵 [API] CALL CHANGE PASSWORD → $url");

    try {
      final body = jsonEncode({
        "oldPassword": oldPassword,
        "newPassword": newPassword,
      });

      final res = await _http
          .post(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] Status: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] ERROR CHANGE PASSWORD: $e");
      return _errorResponse(e);
    }
  }

  //Xoá tài khoản
  static Future<http.Response> deleteAccount({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/accountdriverapi/delete");

    print("🔵 [API] CALL DELETE ACCOUNT → $url");

    try {
      final res = await _http
          .post(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 30));

      print("📥 [API] Status: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] ERROR DELETE ACCOUNT: $e");
      return _errorResponse(e);
    }
  }

  //Nạp tiền vào ví tài xế
  static Future<http.Response> depositWallet({
    required String accessToken,
    required double amount,
    required String content,
  }) async {
    final url = Uri.parse("$apiOrigin/api/paymentapi/deposite");

    print("🔵 [API] DEPOSIT WALLET → $url");
    print("➡️ amount: $amount | content: $content");

    try {
      final body = jsonEncode({"amount": amount, "content": content});

      final res = await _http
          .post(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
              "Content-Type": "application/json",
            },
            body: body,
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] DEPOSIT ERROR: $e");
      return _errorResponse(e);
    }
  }

  //lấy danh sách đơn chưa có tài xế nhận
  static Future<http.Response> getWaitingRidesPaged({
    required String accessToken,
    required int page,
    int pageSize = 20,
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/rideapi/waiting"
      "?page=$page&pageSize=$pageSize",
    );

    print("🔵 [API] GET WAITING RIDES PAGED → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] GET WAITING RIDES ERROR: $e");
      return _errorResponse(e);
    }
  }

  //lấy danh sách chuyến xe mà tài xế đang dùng app đã nhận
  static Future<http.Response> getAcceptedRides({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/driverapi/ride-confirmed");

    print("🔵 [API] GET WAITING RIDES → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] GET ACCEPTED RIDES ERROR: $e");
      return _errorResponse(e);
    }
  }

  //xác nhận đơn của tài xế POST
  // xác nhận đơn của tài xế POST
  static Future<http.Response> acceptRide({
    required String accessToken,
    required int id, // id của đơn
    required int rideSource, // 1 = hệ thống, 2 = đơn đẩy tài xế
    String? idempotencyKey,
  }) {
    return sendFinancialCommand(
      'POST',
      Uri.parse("$apiOrigin/api/rideapi/accept/$id/$rideSource"),
      accessToken,
      idempotencyKey: idempotencyKey,
    );
  }

  //lịch sử thay đổi số dư ví của tài xế GET
  static Future<http.Response> getWalletHistory({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/paymentapi/history");

    print("🔵 [API] WALLET HISTORY → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] WALLET HISTORY ERROR: $e");
      return _errorResponse(e);
    }
  }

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

      print("⚠️ getProvinces(): Unexpected response ${response.statusCode}");
      return [];
    } catch (e) {
      print("🔥 getProvinces() ERROR: $e");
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

      print("⚠️ getDistricts: Unexpected response ${response.statusCode}");
      return [];
    } catch (e) {
      print("🔥 getDistricts() ERROR: $e");
      return [];
    }
  }

  static Future<http.Response> autocompleteTrackAsia({
    required String input,
    String? location,
    int size = 10,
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
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/track-asia/place-detail",
    ).replace(queryParameters: {"placeId": placeId});

    try {
      return await _http
          .get(url, headers: {"Accept": "application/json"})
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  static Future<http.Response> reverseTrackAsia({
    required double lat,
    required double lng,
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/track-asia/reverse",
    ).replace(queryParameters: {"lat": lat.toString(), "lng": lng.toString()});

    try {
      return await _http
          .get(url, headers: {"Accept": "application/json"})
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  static Future<http.Response> resolveAddressPoint({
    required double lat,
    required double lng,
  }) async {
    final url = Uri.parse("$apiOrigin/api/v2/address/resolve-point");

    try {
      final body = jsonEncode({"lat": lat, "lng": lng});
      return await _http
          .post(url, headers: _defaultHeaders(), body: body)
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  static Future<http.Response> resolveRoutePreview({
    required RidePointPayload from,
    required RidePointPayload to,
    required int type,
    required String pickupTime,
    required int paymentMethod,
    required int quantity,
  }) async {
    final url = Uri.parse("$apiOrigin/api/v2/address/resolve-route");

    try {
      final body = jsonEncode({
        "from": from.toJson(),
        "to": to.toJson(),
        "type": type,
        "pickupTime": pickupTime,
        "paymentMethod": paymentMethod,
        "quantity": BrokerRideType.normalizeQuantity(
          type: type,
          quantity: quantity,
        ),
      });

      debugPrint("➡️ [resolveRoutePreview] POST $url");
      debugPrint("➡️ [resolveRoutePreview] body: $body");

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
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/driverapi/ride-detail/$rideId/$rideSource",
    );

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      return res;
    } catch (e) {
      return _errorResponse(e);
    }
  }

  // Bắt đầu chuyến đi
  /// The accepted/processing endpoints already supply the current driver's
  /// assigned rides to ActivityHistoryProvider. A broker's created-rides list
  /// grants visibility, never execution rights. Do not infer ownership from
  /// rideSource (which identifies the ride version) or from status alone.
  static Future<bool> canExecuteRide({
    required String accessToken,
    required int rideId,
    required int rideSource,
    required int status,
  }) async {
    if (accessToken.isEmpty ||
        rideId <= 0 ||
        (rideSource != 1 && rideSource != 2) ||
        (status != 2 && status != 3))
      return false;
    final response = status == 2
        ? await getAcceptedRides(accessToken: accessToken)
        : await getProcessingRides(accessToken: accessToken);
    final payload = responseJson(response);
    final data = payload?['data'];
    if (response.statusCode != 200 ||
        payload?['success'] != true ||
        data is! List) {
      return false;
    }
    return data.whereType<Map>().any(
      (item) =>
          int.tryParse('${item['rideId'] ?? item['id']}') == rideId &&
          int.tryParse('${item['rideSource'] ?? 1}') == rideSource &&
          int.tryParse('${item['status']}') == status,
    );
  }

  static final Set<(int, int)> _rideActions = {};

  static Future<http.Response> _executeRide({
    required String accessToken,
    required int rideId,
    required int rideSource,
    required bool start,
  }) async {
    final key = (rideSource, rideId);
    if (!_rideActions.add(key)) {
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'success': false,
            'message': 'Thao tác đang được xử lý. Vui lòng chờ.',
          }),
        ),
        409,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    try {
      // Recheck on every action, including direct calls from activity cards.
      if (!await canExecuteRide(
        accessToken: accessToken,
        rideId: rideId,
        rideSource: rideSource,
        status: start ? 2 : 3,
      )) {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'success': false,
              'message':
                  'Chưa xác nhận được quyền thực hiện hoặc trạng thái chuyến. Vui lòng tải lại.',
            }),
          ),
          403,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return await sendFinancialCommand(
        'PUT',
        Uri.parse(
          '$apiOrigin/api/driverapi/${start ? 'start' : 'complete'}/$rideId/$rideSource',
        ),
        accessToken,
      );
    } finally {
      _rideActions.remove(key);
    }
  }

  static Future<http.Response> startRide({
    required String accessToken,
    required int rideId,
    required int rideSource, // 👈 thêm
  }) {
    return _executeRide(
      accessToken: accessToken,
      rideId: rideId,
      rideSource: rideSource,
      start: true,
    );
  }

  // Hoàn thành chuyến đi
  static Future<http.Response> completeRide({
    required String accessToken,
    required int rideId,
    required int rideSource, // 👈 thêm
  }) {
    return _executeRide(
      accessToken: accessToken,
      rideId: rideId,
      rideSource: rideSource,
      start: false,
    );
  }

  // Lấy danh sách chuyến đang đi (status = 3)
  static Future<http.Response> getProcessingRides({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/driverapi/ride-process");

    print("🔵 [API] GET PROCESSING RIDES → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] GET PROCESSING RIDES ERROR: $e");
      return _errorResponse(e);
    }
  }

  // Lấy lịch sử chuyến xe (status = 4, 5)
  static Future<http.Response> getRideHistory({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/driverapi/ride-history");

    print("🔵 [API] GET RIDE HISTORY → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] GET RIDE HISTORY ERROR: $e");
      return _errorResponse(e);
    }
  }

  static Future<http.Response> getWithdrawalFees(String token) =>
      _http.get(Uri.parse("$apiOrigin/api/withdrawalapi/fees"),
          headers: _authHeaders(token)).timeout(const Duration(seconds: 20));

  //tạo yêu cầu rút tiền
  static Future<http.Response> createWithdrawal({
    String? walletType,
    int? feeVersion,
    required String accessToken,
    required int amount,
    required String bankCode,
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) {
    final body = jsonEncode({
      if (walletType != null) "walletType": walletType,
      if (feeVersion != null) "feeVersion": feeVersion,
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
  }) async {
    final url = Uri.parse("$apiOrigin/api/withdrawalapi/history-withdrawal");

    try {
      return await _http
          .post(
            url,
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
              "Authorization": "Bearer $accessToken",
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  //Lấy danh sách ngân hàng
  static Future<http.Response> getBanks() async {
    final url = Uri.parse("https://api.vietqr.io/v2/banks");
    try {
      return await _http
          .get(
            url,
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 30));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  static Future<http.Response> searchRideByFromDistrict({
    required String accessToken,
    required int fromDistrictId,
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/rideapi/search",
    ).replace(queryParameters: {"fromDistrictId": fromDistrictId.toString()});

    print("🔵 [API] SEARCH RIDE BY DISTRICT → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] SEARCH RIDE ERROR: $e");
      return _errorResponse(e);
    }
  }

  // 19.5 Lấy số đơn của các tỉnh
  static Future<http.Response> getRideCountByProvince({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/rideapi/ride-count-by-province");

    return await _http.get(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $accessToken',
      },
    );
  }

  static Future<http.Response> getRideCountByDistrict({
    required String accessToken,
    required int provinceId,
  }) async {
    final url = Uri.parse(
      "$apiOrigin/api/rideapi/ride-count-by-district/$provinceId",
    );

    print("🔵 [API] GET RIDE COUNT BY DISTRICT → $url");

    try {
      final res = await _http
          .get(
            url,
            headers: {
              "Authorization": "Bearer $accessToken",
              "Accept": "application/json",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] GET RIDE COUNT BY DISTRICT ERROR: $e");
      return _errorResponse(e);
    }
  }

  // API #23.5: Tạo đơn / Đẩy đơn
  // POST $apiOrigin/api/v2/ride/create-broker
  // Bearer Token: Access Token
  static Future<http.Response> createBrokerRide({
    required String accessToken,
    required RidePointPayload from,
    required RidePointPayload to,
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
        "from": from.toJson(),
        "to": to.toJson(),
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

      debugPrint("➡️ [createBrokerRide] POST $url");
      debugPrint(
        "➡️ [createBrokerRide] headers: Authorization=Bearer(${accessToken.isEmpty ? 'EMPTY' : '***'})",
      );
      debugPrint("➡️ [createBrokerRide] body: $body");

      final res = await _http
          .post(
            url,
            headers: {
              "Accept": "application/json",
              "Content-Type": "application/json",
              "Authorization": "Bearer $accessToken",
            },
            body: body,
          )
          .timeout(const Duration(seconds: 30));

      debugPrint("⬅️ [createBrokerRide] status: ${res.statusCode}");

      return res;
    } catch (e, st) {
      debugPrint("🔥 [createBrokerRide] ERROR: $e");
      debugPrint("🔥 [createBrokerRide] STACK: $st");
      return _errorResponse(e);
    }
  }

  // API #24: Lấy danh sách các chuyến đã đẩy lên (status = 1,2,3)
  // GET $apiOrigin/api/rideapi/ride-broker
  // Bearer Token: Access Token
  static Future<http.Response> getBrokerRides({
    required String accessToken,
  }) async {
    final url = Uri.parse("$apiOrigin/api/rideapi/ride-broker");

    try {
      return await _http
          .get(
            url,
            headers: {
              "Accept": "application/json",
              "Authorization": "Bearer $accessToken",
            },
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      return _errorResponse(e);
    }
  }

  ///huỷ chuyển đã bắn (API 25)
  static Future<http.Response> cancelBrokerRide({
    required String accessToken,
    required int rideId,
    String? idempotencyKey,
  }) {
    return sendFinancialCommand(
      'PUT',
      Uri.parse("$apiOrigin/api/rideapi/cancel-broker/$rideId"),
      accessToken,
      idempotencyKey: idempotencyKey,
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
  }) async {
    final url = Uri.parse("$apiOrigin/api/depositapi/create");

    print("🔵 [API] CREATE DEPOSIT REQUEST → $url");
    print("➡️ amount: $amount");

    try {
      final res = await _http
          .post(
            url,
            headers: {
              "Accept": "application/json",
              "Content-Type": "application/json",
              "Authorization": "Bearer $accessToken",
            },
            body: jsonEncode({"amount": amount}),
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] CREATE DEPOSIT REQUEST ERROR: $e");
      return _errorResponse(e);
    }
  }

  // 4.2. API hủy yêu cầu nạp tiền
  static Future<http.Response> cancelDepositRequest({
    required String accessToken,
    required int depositId,
  }) async {
    final url = Uri.parse("$apiOrigin/api/depositapi/cancel/$depositId");

    print("🔵 [API] CANCEL DEPOSIT REQUEST → $url");
    print("➡️ depositId: $depositId");

    try {
      final res = await _http
          .put(
            url,
            headers: {
              "Accept": "application/json",
              "Authorization": "Bearer $accessToken",
            },
          )
          .timeout(const Duration(seconds: 20));

      print("📥 [API] STATUS: ${res.statusCode}");

      return res;
    } catch (e) {
      print("❌ [API] CANCEL DEPOSIT REQUEST ERROR: $e");
      return _errorResponse(e);
    }
  }
}
