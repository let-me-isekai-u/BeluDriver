class BrokerSubmissionInput {
  const BrokerSubmissionInput({
    required this.customerPhone,
    required this.note,
    required this.offerPrice,
    required this.creatorEarn,
  });

  static const maxNoteLength = 2000;

  final String customerPhone;
  final String note;
  final num offerPrice;
  final num creatorEarn;

  static String? normalizePhone(String value) {
    final compact = value.trim().replaceAll(RegExp(r'[ .-]'), '');
    if (RegExp(r'^0\d{9}$').hasMatch(compact)) return compact;
    if (RegExp(r'^\+?84\d{9}$').hasMatch(compact)) {
      return '0${compact.substring(compact.length - 9)}';
    }
    return null;
  }

  Map<String, Object> toJson() => {
    'customerPhone': customerPhone,
    'note': note,
    'offerPrice': offerPrice,
    'creatorEarn': creatorEarn,
  };
}

class BrokerSubmission {
  const BrokerSubmission({
    required this.id,
    required this.code,
    required this.status,
    required this.customerPhone,
    required this.note,
    required this.offerPrice,
    required this.creatorEarn,
    required this.createdDate,
    this.rejectionReason,
    this.brokerRideId,
  });

  factory BrokerSubmission.fromJson(Map<String, dynamic> json) {
    return BrokerSubmission(
      id: json['id'] as int,
      code: json['code'] as String,
      status: json['status'] as int,
      customerPhone: json['customerPhone'] as String,
      note: json['note'] as String,
      offerPrice: json['offerPrice'] as num,
      creatorEarn: json['creatorEarn'] as num,
      createdDate: DateTime.parse(json['createdDate'] as String),
      rejectionReason: json['rejectionReason'] as String?,
      brokerRideId: json['brokerRideId'] as int?,
    );
  }

  final int id;
  final String code;
  final int status;
  final String customerPhone;
  final String note;
  final num offerPrice;
  final num creatorEarn;
  final DateTime createdDate;
  final String? rejectionReason;
  final int? brokerRideId;

  bool get isPending => status == 0;

  String get statusLabel => switch (status) {
    0 => 'Chờ duyệt',
    1 => 'Đã duyệt',
    5 => 'Đã hủy',
    6 => 'Từ chối',
    _ => 'Chưa xác định',
  };
}

class BrokerSubmissionPage {
  const BrokerSubmissionPage({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalCount,
  });

  factory BrokerSubmissionPage.fromJson(Map<String, dynamic> json) {
    return BrokerSubmissionPage(
      items: (json['items'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(BrokerSubmission.fromJson)
          .toList(),
      page: json['page'] as int,
      pageSize: json['pageSize'] as int,
      totalCount: json['totalCount'] as int,
    );
  }

  final List<BrokerSubmission> items;
  final int page;
  final int pageSize;
  final int totalCount;

  bool get hasNextPage => page * pageSize < totalCount;
}
