import 'dart:convert';

import 'package:beludriver_app/services/token_storage.dart';
import 'package:flutter/foundation.dart';

import '../../models/broker_submission.dart';
import '../../models/driver/broker_rides_model.dart';
import '../../models/driver/ride_model.dart';
import '../../services/api_service.dart';
import '../../services/api_response.dart';
import '../../services/broker_submission_api.dart';

class ActivityHistoryProvider extends ChangeNotifier {
  String? actionError;
  List<RideModel> ongoingRides = [];
  List<RideModel> historyRides = [];
  List<BrokerRideItem> brokerRides = [];
  List<BrokerSubmission> _brokerSubmissions = [];
  int _brokerSubmissionPage = 0;
  bool hasMoreBrokerSubmissions = false;
  bool isLoadingMoreBrokerSubmissions = false;
  String? brokerSubmissionError;

  List<BrokerSubmission> get visibleBrokerSubmissions {
    final brokerRideIds = brokerRides.map((ride) => ride.rideId).toSet();
    return _brokerSubmissions
        .where((submission) => !brokerRideIds.contains(submission.brokerRideId))
        .toList();
  }

  Map<int, BrokerSubmission> get submissionsByBrokerRideId => {
    for (final submission in _brokerSubmissions)
      if (submission.brokerRideId case final int id) id: submission,
  };

  bool isLoadingBroker = false;
  bool isBrokerLoaded = false;
  bool isLoadingOngoing = false;
  bool isOngoingLoaded = false;
  bool isLoadingHistory = false;
  bool isHistoryLoaded = false;

  Future<String> _getToken() async {
    return (await TokenStorage.instance.readAccessToken()) ?? '';
  }

  void preloadTabData(int initialTabIndex) {
    switch (initialTabIndex) {
      case 1:
        fetchHistoryRides();
        fetchOngoingRides();
        fetchBrokerRides();
        break;
      case 2:
        fetchBrokerRides();
        fetchOngoingRides();
        fetchHistoryRides();
        break;
      default:
        fetchOngoingRides();
        fetchHistoryRides();
        fetchBrokerRides();
    }
  }

  Future<void> fetchOngoingRides() async {
    isLoadingOngoing = true;
    notifyListeners();

    try {
      final token = await _getToken();
      if (token.isEmpty) {
        ongoingRides = [];
        isOngoingLoaded = true;
        return;
      }

      final responses = await Future.wait([
        ApiService.getAcceptedRides(accessToken: token),
        ApiService.getProcessingRides(accessToken: token),
      ]);

      final acceptedRes = responses[0];
      final processingRes = responses[1];

      final List<RideModel> mergedRides = [];

      if (acceptedRes.statusCode == 200) {
        final body = jsonDecode(acceptedRes.body);
        if (body['success'] == true) {
          final acceptedData = (body['data'] as List? ?? const []);
          mergedRides.addAll(
            acceptedData
                .map((e) => RideModel.fromJson(e))
                .where((ride) => ride.status == 2),
          );
        }
      }

      if (processingRes.statusCode == 200) {
        final body = jsonDecode(processingRes.body);
        if (body['success'] == true) {
          final processingData = (body['data'] as List? ?? const []);
          mergedRides.addAll(
            processingData
                .map((e) => RideModel.fromJson(e))
                .where((ride) => ride.status == 3),
          );
        }
      }

      ongoingRides = _dedupeAndSortOngoingRides(mergedRides);
      isOngoingLoaded = true;
    } catch (e) {
      debugPrint("🔥 Fetch ongoing error: $e");
    } finally {
      isLoadingOngoing = false;
      notifyListeners();
    }
  }

  Future<void> fetchHistoryRides() async {
    isLoadingHistory = true;
    notifyListeners();

    try {
      final token = await _getToken();
      final res = await ApiService.getRideHistory(accessToken: token);

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body['success'] == true) {
          historyRides = (body['data'] as List)
              .map((e) => RideModel.fromJson(e))
              .toList();
          isHistoryLoaded = true;
        }
      }
    } catch (e) {
      debugPrint("🔥 Fetch history error: $e");
    } finally {
      isLoadingHistory = false;
      notifyListeners();
    }
  }

  Future<void> fetchBrokerRides() async {
    if (isLoadingBroker || isLoadingMoreBrokerSubmissions) return;
    isLoadingBroker = true;
    notifyListeners();

    try {
      final token = await _getToken();
      if (token.isEmpty) {
        brokerRides = [];
        _brokerSubmissions = [];
        hasMoreBrokerSubmissions = false;
        isBrokerLoaded = true;
        return;
      }

      await Future.wait([
        _fetchSentBrokerRides(token),
        _fetchBrokerSubmissions(token, page: 1),
      ]);
    } catch (_) {
      brokerSubmissionError = 'Không tải được đầy đủ đơn đã gửi.';
    } finally {
      isLoadingBroker = false;
      notifyListeners();
    }
  }

  Future<void> _fetchSentBrokerRides(String token) async {
    final res = await ApiService.getBrokerRides(accessToken: token);
    if (res.statusCode == 200) {
      final parsed = BrokerRidesResponse.fromRawJson(res.body);
      if (parsed.success) {
        brokerRides = parsed.data;
        isBrokerLoaded = true;
      }
    } else if (res.statusCode == 404) {
      brokerRides = [];
      isBrokerLoaded = true;
    }
  }

  Future<void> _fetchBrokerSubmissions(
    String token, {
    required int page,
  }) async {
    brokerSubmissionError = null;
    final response = await BrokerSubmissionApi.list(
      accessToken: token,
      page: page,
    );
    if (response.statusCode == 404) {
      // Accept a backend that still serves only the original broker history.
      _brokerSubmissions = [];
      hasMoreBrokerSubmissions = false;
      return;
    }
    final json = responseJson(response);
    if (response.statusCode != 200 || json == null) {
      brokerSubmissionError = apiErrorMessage(
        response,
        'Không tải được đơn đã gửi.',
      );
      return;
    }
    final result = BrokerSubmissionPage.fromJson(json);
    final byId = <int, BrokerSubmission>{
      if (page > 1)
        for (final item in _brokerSubmissions) item.id: item,
      for (final item in result.items) item.id: item,
    };
    _brokerSubmissions = byId.values.toList();
    _brokerSubmissionPage = result.page;
    hasMoreBrokerSubmissions = result.hasNextPage;
  }

  Future<void> loadMoreBrokerSubmissions() async {
    if (isLoadingBroker ||
        isLoadingMoreBrokerSubmissions ||
        !hasMoreBrokerSubmissions) {
      return;
    }
    isLoadingMoreBrokerSubmissions = true;
    notifyListeners();
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        brokerSubmissionError = 'Phiên đăng nhập đã hết hạn.';
      } else {
        await _fetchBrokerSubmissions(token, page: _brokerSubmissionPage + 1);
      }
    } catch (_) {
      brokerSubmissionError = 'Không tải được đơn đã gửi.';
    } finally {
      isLoadingMoreBrokerSubmissions = false;
      notifyListeners();
    }
  }

  Future<bool> cancelBrokerSubmission(BrokerSubmission submission) async {
    final token = await _getToken();
    if (token.isEmpty) {
      actionError = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
      return false;
    }
    final response = await BrokerSubmissionApi.cancel(
      accessToken: token,
      id: submission.id,
    );
    final json = responseJson(response);
    if (response.statusCode == 200 && json != null) {
      final updated = BrokerSubmission.fromJson(json);
      _brokerSubmissions = _brokerSubmissions
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      actionError = null;
      notifyListeners();
      return true;
    }
    actionError = apiErrorMessage(response, 'Không thể hủy đơn đã gửi.');
    if (response.statusCode == 409) await fetchBrokerRides();
    return false;
  }

  Future<bool> cancelBrokerRide(BrokerRideItem ride) async {
    actionError = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    final token = await _getToken();
    if (token.isEmpty) return false;

    final res = await ApiService.cancelBrokerRide(
      accessToken: token,
      rideId: ride.rideId,
    );

    if (res.statusCode == 200) {
      actionError = null;
      await fetchBrokerRides();
      return true;
    }

    actionError = apiErrorMessage(res, 'Không thể hủy chuyến.');
    return false;
  }

  Future<bool> startRide(RideModel ride) async {
    actionError = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    final token = await _getToken();
    if (token.isEmpty) return false;

    final res = await ApiService.startRide(
      accessToken: token,
      rideId: ride.id,
      rideSource: ride.rideSource,
    );

    final ok = res.statusCode >= 200 && res.statusCode < 300;
    actionError = ok
        ? null
        : apiErrorMessage(res, 'Không thể bắt đầu chuyến đi.');
    return ok;
  }

  Future<bool> completeRide(RideModel ride) async {
    actionError = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
    final token = await _getToken();
    if (token.isEmpty) return false;

    final res = await ApiService.completeRide(
      accessToken: token,
      rideId: ride.id,
      rideSource: ride.rideSource,
    );

    if (res.statusCode >= 200 && res.statusCode < 300) {
      actionError = null;
      await fetchOngoingRides();
      await fetchHistoryRides();
      return true;
    }

    actionError = apiErrorMessage(res, 'Không thể hoàn thành chuyến đi.');
    return false;
  }

  String summaryCountText({
    required bool isLoaded,
    required bool isLoading,
    required int count,
  }) {
    if (isLoaded) return count.toString();
    if (isLoading) return '...';
    return '--';
  }

  List<RideModel> _dedupeAndSortOngoingRides(List<RideModel> rides) {
    final Map<String, RideModel> uniqueRides = {};

    for (final ride in rides) {
      if (ride.status != 2 && ride.status != 3) continue;
      final key = '${ride.id}_${ride.rideSource}';
      uniqueRides[key] = ride;
    }

    final result = uniqueRides.values.toList()
      ..sort((a, b) {
        try {
          return DateTime.parse(
            b.createdAt,
          ).compareTo(DateTime.parse(a.createdAt));
        } catch (_) {
          return 0;
        }
      });

    return result;
  }
}
