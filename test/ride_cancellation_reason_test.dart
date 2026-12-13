
import 'package:beludriver_app/models/driver/broker_rides_model.dart';
import 'package:beludriver_app/models/driver/ride_detail_model.dart';
import 'package:beludriver_app/models/driver/ride_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trip history and detail display an optional cancellation reason', () {
    final cancelled = {'status': 5, 'cancellationReason': 'PICKUP_EXPIRED'};
    expect(RideModel.fromJson(cancelled).cancellationReasonLabel,
        'Hệ thống hủy vì quá giờ đón');
    expect(RideDetailModel.fromJson(cancelled).cancellationReasonLabel,
        'Hệ thống hủy vì quá giờ đón');
    expect(BrokerRideItem.fromJson({
      'status': 5,
      'cancellationReason': 'DRIVER',
    }).cancellationReasonLabel, 'Tài xế hủy');
    expect(RideModel.fromJson({'status': 5}).cancellationReasonLabel, isNull);
    expect(RideModel.fromJson({'status': 4}).cancellationReasonLabel, isNull);
  });
}
