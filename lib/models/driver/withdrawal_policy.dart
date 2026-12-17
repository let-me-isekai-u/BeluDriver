class WithdrawalPolicy {
  final int version;
  final int depositFee;
  final List<({int minimum, int basisPoints})> tiers;

  WithdrawalPolicy.fromJson(Map<String, dynamic> data)
    : version = data['version'] as int,
      depositFee = data['depositFee'] as int,
      tiers = (data['tiers'] as List)
          .map(
            (tier) => (
              minimum: tier['minimum'] as int,
              basisPoints: tier['basisPoints'] as int,
            ),
          )
          .toList() {
    if (tiers.isEmpty) throw const FormatException('Thiếu mốc rút tiền');
  }

  // Preview only. The API checks the policy version and recalculates the fee.
  int? preview(int amount, {required bool reward}) {
    if (!reward) return depositFee;
    if (amount < tiers.first.minimum) return null;
    final rate = tiers.lastWhere((t) => t.minimum <= amount).basisPoints;
    return (amount * rate + 5000) ~/ 10000;
  }
}
