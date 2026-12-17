import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../models/driver/withdrawal_policy.dart';
import '../../services/api_service.dart';
import '../../services/api_response.dart';
import '../../services/token_storage.dart';
import '../../ui/ui.dart';
import '../../validation/withdrawal_validation.dart';
import '../popup_list/withdraw_request_failed_popup.dart';

class WithdrawDialogContent extends StatefulWidget {
  final double currentWallet;
  final double rewardWallet;
  final int driverId;

  const WithdrawDialogContent({
    super.key,
    required this.currentWallet,
    this.rewardWallet = 0,
    required this.driverId,
  });

  @override
  State<WithdrawDialogContent> createState() => _WithdrawDialogContentState();
}

class _WithdrawDialogContentState extends State<WithdrawDialogContent> {
  final _amountController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();

  String? _selectedBankCode;
  String? _selectedBankName;
  String? _selectedBankShortName;

  List<dynamic> _banks = [];
  List<dynamic> _filteredBanks = [];

  bool _isSubmitting = false;
  String? _validationError;
  WithdrawalPolicy? _policy;
  bool _loadingFees = true;
  bool _reward = false;
  bool _uncertain = false;
  double get _balance => _reward ? widget.rewardWallet : widget.currentWallet;
  String _money(num amount) =>
      '${NumberFormat.decimalPattern("vi").format(amount)} đ';

  Future<void> _fetchFees() async {
    setState(() {
      _loadingFees = true;
      _policy = null;
    });
    try {
      final token = await TokenStorage.instance.readAccessToken();
      if (token == null || token.isEmpty) return;
      final res = await ApiService.getWithdrawalFees(token);
      if (res.statusCode == 200 && mounted) {
        _policy = WithdrawalPolicy.fromJson(responseJson(res)!);
      }
    } catch (_) {
      // A missing quote must never fall back to the legacy deposit command.
    } finally {
      if (mounted) setState(() => _loadingFees = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _accountNumberController.dispose();
    _accountNameController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _fetchBanks();
    _fetchFees();
  }

  Future<void> _fetchBanks() async {
    try {
      final res = await ApiService.getBanks();
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body["code"] == "00" && mounted) {
          setState(() {
            _banks = body["data"];
            _filteredBanks = body["data"];
          });
        }
      }
    } catch (_) {}
  }

  void _showBankPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    "Chọn ngân hàng",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: "Tìm ngân hàng...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      setModalState(() {
                        _filteredBanks = _banks.where((bank) {
                          final q = value.toLowerCase();
                          return bank['name'].toString().toLowerCase().contains(
                                q,
                              ) ||
                              bank['shortName']
                                  .toString()
                                  .toLowerCase()
                                  .contains(q);
                        }).toList();
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _filteredBanks.length,
                      itemBuilder: (context, index) {
                        final bank = _filteredBanks[index];
                        return ListTile(
                          leading: Image.network(bank['logo'], width: 35),
                          title: Text(bank['shortName']),
                          onTap: () {
                            setState(() {
                              _selectedBankCode = bank['code'];
                              _selectedBankName = bank['name'];
                              _selectedBankShortName = bank['shortName'];
                            });
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmWithdraw() async {
    if (_isSubmitting || _uncertain) return;
    final error = validateWithdrawal(
      amountText: _amountController.text,
      currentWallet: _balance,
      bankCode: _selectedBankCode,
      bankName: _selectedBankName,
      accountNumber: _accountNumberController.text.trim(),
      accountName: _accountNameController.text,
    );
    setState(() => _validationError = error);
    if (error != null) return;
    final amount = int.parse(_amountController.text.replaceAll(',', '').trim());
    final fee = _policy?.preview(amount, reward: _reward);
    if (fee == null || fee >= amount) {
      setState(
        () => _validationError = _policy == null
            ? 'Vui lòng tải biểu phí trước khi rút.'
            : fee == null
            ? 'Chưa đạt mức rút tối thiểu.'
            : 'Số tiền rút phải lớn hơn phí.',
      );
      return;
    }
    await _submitWithdraw(amount);
  }

  Future<void> _submitWithdraw(int amount) async {
    setState(() => _isSubmitting = true);

    try {
      final token = (await TokenStorage.instance.readAccessToken()) ?? '';

      if (token.isEmpty) {
        if (!mounted) return;
        await WithdrawRequestFailedPopup.show(
          context,
          message: "Không tìm thấy phiên đăng nhập. Vui lòng đăng nhập lại.",
        );
        return;
      }

      final res = await ApiService.createWithdrawal(
        accessToken: token,
        amount: amount,
        walletType: _reward ? 'reward' : 'deposit',
        feeVersion: _policy!.version,
        bankCode: _selectedBankCode!,
        bankName: _selectedBankName!,
        accountNumber: _accountNumberController.text.trim(),
        accountName: _accountNameController.text.trim().toUpperCase(),
      );

      if (!mounted) return;

      if (res.statusCode == 200) {
        Navigator.pop(context, true);
        return;
      }

      final code = responseJson(res)?['code'];
      if (code == 'operation_pending' || res.statusCode >= 500) {
        setState(() {
          _uncertain = true;
          _validationError =
              'Chưa xác nhận được kết quả. Kiểm tra lịch sử rút tiền trước khi tạo lệnh mới.';
        });
        return;
      }
      if (code == 'fee_version_changed') {
        await _fetchFees();
        if (!mounted) return;
        setState(
          () => _validationError =
              'Biểu phí vừa thay đổi. Kiểm tra lại phí và số thực nhận trước khi gửi.',
        );
        return;
      }
      await WithdrawRequestFailedPopup.show(
        context,
        message: apiErrorMessage(res, 'Không thể gửi yêu cầu rút tiền.'),
      );
    } catch (_) {
      if (!mounted) return;
      _uncertain = true;
      setState(
        () => _validationError =
            'Chưa xác nhận được kết quả rút tiền. Vui lòng kiểm tra lịch sử trước khi thử lại.',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount =
        int.tryParse(_amountController.text.replaceAll(',', '')) ?? 0;
    final policy = _policy;
    final fee = policy?.preview(amount, reward: _reward);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<bool>(
            initialValue: _reward,
            decoration: const InputDecoration(
              labelText: 'Rút từ ví',
              border: OutlineInputBorder(),
            ),
            isExpanded: true,
            items: const [
              DropdownMenuItem(value: false, child: Text('Ký quỹ')),
              DropdownMenuItem(value: true, child: Text('Lương thưởng')),
            ],
            onChanged: _isSubmitting || _uncertain
                ? null
                : (value) => setState(() {
                    _reward = value ?? false;
                    _validationError = null;
                  }),
          ),
          const SizedBox(height: 10),
          Text(
            'Khả dụng · ${_money(_balance)}',
            style: const TextStyle(
              color: Brand.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_loadingFees)
            const Text('Đang tải biểu phí…')
          else if (policy == null)
            TextButton(
              onPressed: _fetchFees,
              child: const Text('Chưa tải được biểu phí. Thử lại'),
            )
          else if (!_reward)
            Text('Phí cố định ${_money(policy.depositFee)} mỗi lần rút.')
          else
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                'Tối thiểu ${_money(policy.tiers.first.minimum)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              subtitle: const Text('Xem biểu phí lương thưởng'),
              children: [
                for (final t in policy.tiers)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Từ ${_money(t.minimum)} · ${NumberFormat.decimalPattern("vi").format(t.basisPoints / 100)}%',
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            enabled: !_isSubmitting && !_uncertain,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(14),
            ],
            onChanged: (_) => setState(() => _validationError = null),
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: Brand.ink,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              labelText: "Số tiền muốn rút",
              labelStyle: const TextStyle(color: Brand.inkMuted),
              prefixIcon: const Icon(Icons.payments_outlined),
              suffixText: "đ",
              suffixStyle: TextStyle(
                color: Brand.navy,
                fontWeight: FontWeight.w800,
              ),
              filled: true,
              fillColor: Brand.b50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Brand.navy),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (amount > 0 && policy != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Brand.b50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: fee == null || fee >= amount
                  ? Text(
                      fee == null
                          ? 'Tối thiểu ${_money(policy.tiers.first.minimum)}'
                          : 'Số tiền phải lớn hơn phí',
                      style: const TextStyle(color: Brand.danger),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tạm trừ ${_money(amount)}'),
                        Text('Phí rút ${_money(fee)}'),
                        Text(
                          'Thực nhận ${_money(amount - fee)}',
                          style: const TextStyle(
                            color: Brand.navy,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
            ),
          InkWell(
            onTap: _isSubmitting ? null : () => _showBankPicker(context),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: "Ngân hàng",
                labelStyle: const TextStyle(color: Brand.inkMuted),
                prefixIcon: const Icon(Icons.account_balance_rounded),
                filled: true,
                fillColor: Brand.b50,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
              child: Text(
                _selectedBankShortName ?? "Chạm để chọn",
                style: TextStyle(
                  color: _selectedBankShortName == null
                      ? Brand.inkMuted
                      : Brand.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _accountNumberController,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              color: Brand.ink,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              labelText: "Số tài khoản",
              labelStyle: const TextStyle(color: Brand.inkMuted),
              prefixIcon: const Icon(Icons.credit_card_rounded),
              filled: true,
              fillColor: Brand.b50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Brand.navy),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _accountNameController,
            style: const TextStyle(
              color: Brand.ink,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              labelText: "Tên chủ tài khoản",
              labelStyle: const TextStyle(color: Brand.inkMuted),
              prefixIcon: const Icon(Icons.person_outline_rounded),
              filled: true,
              fillColor: Brand.b50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Brand.navy),
              ),
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                _validationError!,
                style: const TextStyle(
                  color: Brand.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting || _uncertain ? null : _confirmWithdraw,
              style: ElevatedButton.styleFrom(
                backgroundColor: Brand.danger,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text("Gửi yêu cầu rút tiền"),
            ),
          ),
        ],
      ),
    );
  }
}
