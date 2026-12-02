import 'package:beludriver_app/models/driver/broker_rides_model.dart';
import 'package:beludriver_app/models/driver/ride_detail_model.dart';
import 'package:beludriver_app/models/route_estimate.dart';
import 'package:beludriver_app/models/waiting_ride_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('driver sees the same estimate before accepting, after pushing and in details', () {
    final data = {'routeDistanceM': 34500, 'routeDurationS': 3900};
    final waiting = WaitingRide.fromJson(data);
    final pushed = BrokerRideItem.fromJson(data);
    final detail = RideDetailModel.fromJson(data);
    for (final estimate in [
      (waiting.routeDistanceM, waiting.routeDurationS),
      (pushed.routeDistanceM, pushed.routeDurationS),
      (detail.routeDistanceM, detail.routeDurationS),
    ]) {
      expect(routeEstimateLabel(estimate.$1, estimate.$2), '34,5 km · 1 giờ 5 phút');
    }
    expect(routeEstimateLabel(null, null), 'Chưa có ước tính');
  });
}
