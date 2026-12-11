import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/broker_submission.dart';
import '../../services/api_response.dart';
import '../../services/broker_submission_api.dart';
import '../../services/token_storage.dart';
import '../../ui/ui.dart';
import '../popup_list/action_success_popup.dart';

class DriverBookingScreen extends StatefulWidget {
  const DriverBookingScreen({
    super.key,
    this.onGoToPushedOrdersTab,
    this.closeOnSuccess = false,
  });

  final VoidCallback? onGoToPushedOrdersTab;
  final bool closeOnSuccess;

  @override
  State<DriverBookingScreen> createState() => _DriverBookingScreenState();
}

class _DriverBookingScreenState extends State<DriverBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _note = TextEditingController();
  final _offer = TextEditingController();
  final _earn = TextEditingController();

  BrokerSubmissionAttempt? _pending;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _phone.dispose();
    _note.dispose();
    _offer.dispose();
    _earn.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_sending || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sending = true;
      _error = null;
    });

    BrokerSubmission? submitted;
    try {
      final token = await TokenStorage.instance.readAccessToken();
      if (token == null || token.isEmpty) {
        _error = 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';
        return;
      }

      final attempt = _pending ??= BrokerSubmissionAttempt(
        BrokerSubmissionInput(
          customerPhone: BrokerSubmissionInput.normalizePhone(_phone.text)!,
          note: _note.text.trim(),
          offerPrice: int.parse(_offer.text),
          creatorEarn: int.parse(_earn.text),
        ),
      );
      final response = await attempt.submit(token);

      if (!mounted) return;
      final body = responseJson(response);
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          body != null) {
        submitted = BrokerSubmission.fromJson(body);
        _pending = null;
        _formKey.currentState!.reset();
        _phone.clear();
        _note.clear();
        _offer.clear();
        _earn.clear();
      } else {
        final code = body?['code'];
        final definitiveRejection =
            response.statusCode >= 400 &&
            response.statusCode < 500 &&
            response.statusCode != 401 &&
            response.statusCode != 408 &&
            response.statusCode != 429 &&
            code != 'operation_pending';
        if (definitiveRejection) {
          _pending = null;
        }
        _error = response.statusCode == 404
            ? 'Máy chủ chưa hỗ trợ gửi đơn rút gọn.'
            : apiErrorMessage(response, 'Chưa xác nhận được kết quả gửi đơn.');
      }
    } catch (_) {
      _error = 'Chưa xác nhận được kết quả gửi đơn.';
    } finally {
      if (mounted) setState(() => _sending = false);
    }

    if (!mounted || submitted == null) return;
    await ActionSuccessPopup.show(
      context,
      title: 'Đã gửi đơn',
      message: 'Đơn ${submitted.code} · ${submitted.statusLabel}',
      buttonText: widget.onGoToPushedOrdersTab == null
          ? 'Đóng'
          : 'Xem đơn đã đẩy',
    );
    if (!mounted) return;
    if (widget.closeOnSuccess) {
      Navigator.of(context).pop(true);
    } else {
      widget.onGoToPushedOrdersTab?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _sending || _pending != null;
    final fields = SafeArea(
      top: widget.closeOnSuccess,
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.closeOnSuccess) ...[
                Text(
                  'Đẩy đơn',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _phone,
                readOnly: locked,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'SĐT khách'),
                validator: (value) {
                  if (BrokerSubmissionInput.normalizePhone(value ?? '') ==
                      null) {
                    return 'Nhập số điện thoại khách hợp lệ.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _note,
                readOnly: locked,
                minLines: 4,
                maxLines: 8,
                maxLength: BrokerSubmissionInput.maxNoteLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Mô tả đơn',
                  hintText:
                      'Tên khách, loại chuyến, số người, điểm đón, điểm trả và giờ đón',
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Nhập mô tả để quản trị viên hoàn thiện đơn.'
                    : null,
              ),
              const SizedBox(height: 8),
              _moneyField(
                label: 'Giá chào',
                controller: _offer,
                readOnly: locked,
                minimum: 1,
              ),
              const SizedBox(height: 16),
              _moneyField(
                label: 'Tiền cắt',
                controller: _earn,
                readOnly: locked,
                minimum: 0,
                maximum: () => int.tryParse(_offer.text),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                if (_pending != null)
                  const Text(
                    'Bạn có thể gửi lại cùng đơn để kiểm tra kết quả.',
                  ),
              ],
              const SizedBox(height: 20),
              PrimaryCta(
                label: _pending == null ? 'Gửi đơn' : 'Gửi lại đơn',
                icon: Icons.send_outlined,
                loading: _sending,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
    if (!widget.closeOnSuccess) {
      return Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: fields,
      );
    }
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        appBar: AppBar(title: const Text('Đẩy đơn')),
        body: fields,
      ),
    );
  }

  Widget _moneyField({
    required String label,
    required TextEditingController controller,
    required bool readOnly,
    required int minimum,
    int? Function()? maximum,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: readOnly,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(16),
      ],
      decoration: InputDecoration(labelText: label, suffixText: 'đ'),
      validator: (value) {
        final amount = int.tryParse(value ?? '');
        if (amount == null || amount < minimum) {
          return 'Nhập ${label.toLowerCase()} hợp lệ.';
        }
        final limit = maximum?.call();
        if (limit != null && amount > limit) {
          return 'Tiền cắt không được lớn hơn giá chào.';
        }
        return null;
      },
    );
  }
}
