class WithdrawalHistoryModel {
  final int id;
  final double amount;
  final String walletType;
  final double fee;
  final double netAmount;
  final int? feeVersion;
  bool get rejected => status == 'Từ chối';
  final String status;
  final String createDate;
  final String? reasonCancel;

  WithdrawalHistoryModel({
    required this.id,
    required this.amount,
    required this.fee,
    required this.netAmount,
    required this.walletType,
    this.feeVersion,
    required this.status,
    required this.createDate,
    this.reasonCancel,
  });

  factory WithdrawalHistoryModel.fromJson(Map<String, dynamic> json) {
    return WithdrawalHistoryModel(
      id: json['id'] ?? 0,
      amount: (json['amount'] as num).toDouble(),
      fee: (json['fee'] as num?)?.toDouble() ?? 0,
      netAmount: ((json['netAmount'] ?? json['amount']) as num).toDouble(),
      walletType: json['walletType'] ?? 'deposit',
      feeVersion: json['feeVersion'] as int?,
      status: json['status'] ?? '',
      createDate: json['createdDate'] ?? '',
      reasonCancel: json['reasonCancel'],
    );
  }
}
