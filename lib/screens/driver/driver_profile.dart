import 'dart:async';
import 'dart:convert';

import 'package:beludriver_app/services/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app_theme.dart';
import '../../config/support_contact.dart';
import '../../models/driver/driver_profile_model.dart';
import '../../models/driver_onboarding_status_dto.dart';
import '../../providers/driver/deposit_provider.dart';
import '../../providers/driver/profile_provider.dart';
import '../../providers/routes/register_route_provider.dart';
import '../../services/api_service.dart';
import '../../services/client_usage.dart';
import '../../widgets/client_usage_consent.dart';
import '../../widgets/driver_ui.dart';
import '../change_password_screen.dart';
import '../popup_list/withdraw_request_failed_popup.dart';
import '../popup_list/withdraw_request_success_popup.dart';
import '../register_route/register_route_popup.dart';
import 'driver_login_screen.dart';
import 'driver_update_profile_screen.dart';
import 'wallet_history_screen.dart';
import '../../ui/ui.dart';

enum _DriverSettingsAction { changeRoute, editProfile, changePassword, privacy, deleteAccount }

class DriverProfileScreen extends StatelessWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProfileProvider()),
        ChangeNotifierProvider(create: (_) => DepositProvider()),
      ],
      child: const _DriverProfileView(),
    );
  }
}

class _DriverDepositInfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _DriverDepositInfoTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Brand.canvas,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0x33041565),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontWeight: FontWeight.w800,
              fontSize: 15,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverProfileView extends StatefulWidget {
  const _DriverProfileView();

  @override
  State<_DriverProfileView> createState() => _DriverProfileViewState();
}

class _DriverProfileViewState extends State<_DriverProfileView> {
  bool _isOnboardingExpanded = false;
  bool _isSelectedProvincesExpanded = false;
  bool _isRoutesExpanded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<ProfileProvider>();
      final hasToken = await provider.loadProfile();

      if (!mounted) return;
      if (!hasToken) {
        _goToLogin();
      }
    });
  }

  void _goToLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const DriverLoginScreen()),
          (_) => false,
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  String _boolToVietnamese(bool value) {
    return value ? 'Có' : 'Không';
  }

  Color _kycStatusColor(int kycStatus) {
    return kycStatus == 2 ? Brand.success : Brand.warning;
  }

  Future<void> _handleDeleteAccount(ProfileProvider provider) async {
    final success = await provider.deleteAccount();

    if (!mounted) return;

    if (success) {
      unawaited(context.read<ClientUsage?>()?.forget());
      _goToLogin();
    } else {
      _showError("Xoá tài khoản thất bại");
    }
  }

  Future<void> _handleLogout(ProfileProvider provider) async {
    try {
      await provider.logout();
      if (!mounted) return;
      _goToLogin();
    } on TokenStorageException catch (e) {
      if (mounted) _showError(e.toString());
    }
  }

  Future<void> _handleOpenZalo(ProfileProvider provider) async {
    final success = await provider.openZalo();
    if (!mounted) return;
    if (!success) {
      _showError("Không thể mở Zalo");
    }
  }

  Future<void> _handleCallSupport(ProfileProvider provider) async {
    final success = await provider.callSupport();
    if (!mounted) return;
    if (!success) {
      _showError("Không thể gọi điện");
    }
  }

  Future<void> _handleChangeRoute(ProfileProvider provider) async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ChangeNotifierProvider(
        create: (_) => RegisterRouteProvider(),
        child: const RegisterRoutePopup(),
      ),
    );

    if (!mounted) return;
    if (updated == true) {
      await provider.loadProfile();
    }
  }

  String _mapNextStepLabel(String nextStep) {
    switch (nextStep.trim().toLowerCase()) {
      case 'select_route':
      case 'register_route':
        return 'Đăng ký tuyến';
      case 'submit_kyc':
        return 'Bổ sung hồ sơ KYC';
      case 'resubmit_kyc':
        return 'Cập nhật lại hồ sơ KYC';
      case 'waiting_kyc_approval':
        return 'Chờ duyệt hồ sơ KYC';
      case 'ready':
        return 'Sẵn sàng hoạt động';
      default:
        return nextStep.isEmpty ? 'Không xác định' : nextStep;
    }
  }

  String _mapKycStatusLabel(String status) {
    switch (status.trim().toLowerCase()) {
      case 'pending':
        return 'Đang chờ duyệt';
      case 'approved':
        return 'Đã duyệt';
      case 'rejected':
        return 'Bị từ chối';
      case 'notstarted':
      case 'not_started':
        return 'Chưa gửi hồ sơ';
      default:
        return status.isEmpty ? 'Không xác định' : status;
    }
  }

  String _formatWallet(double amount) {
    return '${NumberFormat('#,###', 'vi_VN').format(amount.round())} đ';
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomSafe = MediaQuery.of(context).padding.bottom;

    return Consumer<ProfileProvider>(
      builder: (context, provider, _) {
        final DriverProfileModel? profile = provider.profile;
        final DriverOnboardingStatusDto? onboarding = provider.onboardingStatus;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            title: Text(
              'Hồ sơ tài xế',
              style: TextStyle(
                color: Brand.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            iconTheme: IconThemeData(color: Brand.navy),
            centerTitle: true,
            actions: [
              if (profile != null && !provider.loading)
                _buildSettingsMenu(theme, provider, profile),
              const SizedBox(width: 6),
            ],
          ),
          body: provider.loading
              ? Center(
            child: CircularProgressIndicator(
              color: Brand.navy,
            ),
          )
              : profile == null
              ? const DriverEmptyState(
            icon: Icons.person_off_rounded,
            title: 'Không có dữ liệu hồ sơ',
            message:
            'Thử tải lại hoặc đăng nhập lại.',
          )
              : RefreshIndicator(
            onRefresh: provider.loadProfile,
            color: Brand.navy,
            child: ListView(
              physics: const ClampingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                bottomSafe + 24,
              ),
              children: [
                _FadeSlideIn(
                  index: 0,
                  child: _buildHero(
                    context,
                    theme,
                    provider,
                    profile,
                    onboarding,
                  ),
                ),
                const SizedBox(height: 12),
                _FadeSlideIn(
                  index: 1,
                  child: _buildQuickActions(context, provider),
                ),
                const SizedBox(height: 12),
                _FadeSlideIn(
                  index: 2,
                  child: _buildInfoCard(theme, profile, onboarding),
                ),
                const SizedBox(height: 16),
                _FadeSlideIn(
                  index: 3,
                  child: _buildLogoutButton(provider),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Thẻ đầu trang (gọn): danh tính + trạng thái + số dư + Nạp/Rút
  // ---------------------------------------------------------------------------

  Widget _buildHero(
      BuildContext context,
      ThemeData theme,
      ProfileProvider provider,
      DriverProfileModel profile,
      DriverOnboardingStatusDto? onboarding,
      ) {
    final canReceive = onboarding?.canReceiveRide ?? false;
    final statusLabel = onboarding == null
        ? 'Đang đồng bộ'
        : _mapKycStatusLabel(onboarding.kycStatusText);
    final hasAvatar = profile.avatarUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Brand.navy, Brand.b700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Brand.navy.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
                child: CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white,
                  backgroundImage:
                  hasAvatar ? NetworkImage(profile.avatarUrl) : null,
                  child: hasAvatar
                      ? null
                      : Icon(
                    Icons.person_rounded,
                    size: 28,
                    color: Brand.navy,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName.isEmpty
                          ? "Chưa cập nhật tên"
                          : profile.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color: Brand.b200,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            profile.phone,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Brand.b200,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _HeroChip(
                label: statusLabel,
                icon: Icons.verified_user_rounded,
                iconColor: Colors.white,
              ),
              _HeroChip(
                label: canReceive
                    ? "Có thể nhận chuyến"
                    : "Chưa sẵn sàng nhận chuyến",
                icon: canReceive
                    ? Icons.check_circle_rounded
                    : Icons.timelapse_rounded,
                iconColor: canReceive ? const Color(0xFF4ADE80) : Brand.lane,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 14,
                            color: Brand.b200,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Số dư ví',
                            style: TextStyle(
                              color: Brand.b200,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _formatWallet(profile.wallet),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _HeroAction(
                  icon: Icons.add_card_rounded,
                  label: 'Nạp tiền',
                  onTap: () => _showDepositDialog(context, theme, provider),
                ),
                const SizedBox(width: 4),
                _HeroAction(
                  icon: Icons.payments_outlined,
                  label: 'Rút tiền',
                  onTap: () => _showWithdrawDialog(context, provider, profile),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Lối tắt: Lịch sử tài chính + Liên hệ hỗ trợ
  // ---------------------------------------------------------------------------

  Widget _buildQuickActions(BuildContext context, ProfileProvider provider) {
    return Row(
      children: [
        Expanded(
          child: _QuickTile(
            icon: Icons.history_rounded,
            label: 'Lịch sử tài chính',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletHistoryScreen()),
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _QuickTile(
            icon: Icons.headset_mic_rounded,
            label: 'Liên hệ hỗ trợ',
            onTap: () => _showSupportDialog(context, provider),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Thẻ thông tin: biển số, email và các mục mở rộng
  // ---------------------------------------------------------------------------

  Widget _buildInfoCard(
      ThemeData theme,
      DriverProfileModel profile,
      DriverOnboardingStatusDto? onboarding,
      ) {
    const divider = Divider(
      height: 1,
      thickness: 1,
      indent: 62,
      endIndent: 16,
      color: Brand.lineSoft,
    );

    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Brand.line),
      ),
      child: Column(
        children: [
          _buildInfoLine(
            icon: Icons.directions_car_outlined,
            label: 'Biển số xe',
            value: profile.licenseNumber.isEmpty
                ? 'Chưa cập nhật'
                : profile.licenseNumber,
          ),
          divider,
          _buildInfoLine(
            icon: Icons.email_outlined,
            label: 'Email',
            value: profile.email.isEmpty ? 'Chưa cập nhật' : profile.email,
          ),
          const Divider(height: 1, thickness: 1, color: Brand.line),
          _buildOnboardingSection(theme, onboarding),
          divider,
          _buildSelectedProvincesSection(theme, profile),
          divider,
          _buildRoutesSection(theme, profile),
        ],
      ),
    );
  }

  Widget _buildInfoLine({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Brand.b50,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: Brand.navy, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Brand.inkMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    color: Brand.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(ProfileProvider provider) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _handleLogout(provider),
        icon: const Icon(Icons.logout_rounded),
        label: const Text("Đăng xuất tài khoản"),
        style: OutlinedButton.styleFrom(
          foregroundColor: Brand.danger,
          side: const BorderSide(color: Brand.danger),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Nạp tiền / QR / Rút tiền
  // ---------------------------------------------------------------------------

  void _showDepositDialog(
      BuildContext parentContext,
      ThemeData theme,
      ProfileProvider provider,
      ) {
    final TextEditingController amountController = TextEditingController();
    final depositProvider = parentContext.read<DepositProvider>();
    final scaffoldMessenger = ScaffoldMessenger.of(parentContext);

    bool isSubmitting = false;

    showDialog(
      context: parentContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            actionsPadding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            title: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Brand.navy.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    color: Brand.navy,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Nạp tiền vào ví",
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Brand.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Nhập số tiền, hệ thống sẽ tạo mã QR chuyển khoản.",
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Brand.inkMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Brand.b50,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Brand.navy.withValues(
                        alpha: 0.12,
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Số tiền cần nạp",
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Brand.inkMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: amountController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          color: Brand.ink,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: InputDecoration(
                          hintText: "Ví dụ: 100000",
                          hintStyle: TextStyle(
                            color: Brand.inkSubtle,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                          prefixIcon: Icon(
                            Icons.payments_outlined,
                            color: Brand.navy,
                          ),
                          suffixText: "đ",
                          suffixStyle: TextStyle(
                            color: Brand.navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                          filled: true,
                          fillColor: const Color(0x1A041565),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 18,
                          ),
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
                            borderSide: BorderSide(
                              color: Brand.navy,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text("Huỷ"),
                ),
              ),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                    final amount = int.tryParse(
                      amountController.text.replaceAll(',', '').trim(),
                    );

                    if (amount == null || amount <= 0) {
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                          content: Text("Vui lòng nhập số tiền hợp lệ"),
                        ),
                      );
                      return;
                    }

                    final token = (await TokenStorage.instance.readAccessToken()) ?? '';

                    if (token.isEmpty) {
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                          content: Text("Không tìm thấy access token"),
                        ),
                      );
                      return;
                    }

                    setState(() => isSubmitting = true);

                    final ok = await depositProvider.createDepositRequest(
                      accessToken: token,
                      amount: amount,
                    );

                    if (!parentContext.mounted) return;

                    setState(() => isSubmitting = false);

                    if (!ok) {
                      scaffoldMessenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            depositProvider.errorMessage ??
                                "Không thể tạo yêu cầu nạp tiền",
                          ),
                        ),
                      );
                      return;
                    }

                    final content = depositProvider.depositContent;
                    if (content == null || content.isEmpty) {
                      scaffoldMessenger.showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Không nhận được nội dung chuyển khoản",
                          ),
                        ),
                      );
                      return;
                    }

                    Navigator.pop(dialogContext);

                    _showQRDialog(
                      parentContext,
                      theme,
                      amount,
                      content,
                      provider,
                      depositProvider,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Brand.navy,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : const Text("Tạo yêu cầu"),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showQRDialog(
      BuildContext parentContext,
      ThemeData theme,
      int amount,
      String content,
      ProfileProvider provider,
      DepositProvider depositProvider,
      ) async {
    if (!mounted || !parentContext.mounted) return;

    final qrUrl =
        "https://img.vietqr.io/image/MB-08102002-compact2.png?amount=$amount&addInfo=$content&accountName=CONG%20TY%20CP%20CONG%20NGHE%20VA%20QUAN%20LY%20VAN%20TAI%20DONG%20DUONG";

    int countdown = 300;
    Timer? countdownTimer;

    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (dialogContext, setState) {
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (countdown <= 0) {
                t.cancel();
                Navigator.pop(dialogCtx);
              } else {
                setState(() => countdown--);
              }
            });

            final minutes = countdown ~/ 60;
            final seconds = (countdown % 60).toString().padLeft(2, '0');

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Brand.navy.withValues(
                              alpha: 0.16,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            Icons.qr_code_rounded,
                            color: Brand.navy,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            "QR nạp ví",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Brand.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Brand.canvas,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Text(
                        'CONG TY CP CONG NGHE VA QUAN LY VAN TAI DONG DUONG',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Brand.navy,
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.network(qrUrl, height: 220, width: 220),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _DriverDepositInfoTile(
                            label: 'Số tiền',
                            value: "${NumberFormat('#,###').format(amount)} đ",
                            valueColor: Brand.navy,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DriverDepositInfoTile(
                            label: 'Nội dung',
                            value: content,
                            valueColor: Brand.navy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Còn lại: $minutes:$seconds",
                      style: const TextStyle(
                        color: Brand.danger,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          countdownTimer?.cancel();

                          final token = (await TokenStorage.instance.readAccessToken()) ?? '';
                          if (!dialogCtx.mounted) return;

                          String message;
                          Color color;

                          if (token.isEmpty ||
                              depositProvider.depositId == null) {
                            message = "Không thể huỷ yêu cầu nạp tiền lúc này";
                            color = Colors.orange;
                          } else {
                            final ok = await depositProvider
                                .cancelDepositRequest(
                              accessToken: token,
                              depositId: depositProvider.depositId!,
                            );
                            message = ok
                                ? "Huỷ yêu cầu nạp tiền thành công"
                                : (depositProvider.errorMessage ??
                                "Không thể huỷ yêu cầu nạp tiền");
                            color = ok ? Colors.green : Colors.orange;
                          }

                          if (dialogCtx.mounted) {
                            Navigator.pop(dialogCtx);
                          }
                          if (!parentContext.mounted) return;
                          ScaffoldMessenger.of(parentContext).showSnackBar(
                            SnackBar(
                              content: Text(message),
                              backgroundColor: color,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 52),
                          backgroundColor: Brand.danger,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text("Huỷ yêu cầu"),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((value) async {
      countdownTimer?.cancel();
      await provider.loadProfile();
    });
  }

  void _showWithdrawDialog(
      BuildContext context,
      ProfileProvider provider,
      DriverProfileModel profile,
      ) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Brand.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.payments_outlined,
                color: Brand.danger,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                "Rút tiền",
                style: theme.textTheme.titleLarge?.copyWith(
                  color: Brand.ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: ProfileWithdrawDialogContent(
          currentWallet: profile.wallet.toDouble(),
          driverId: profile.id,
        ),
      ),
    ).then((value) {
      if (value == true) {
        provider.loadProfile().then((_) async {
          if (!context.mounted) return;
          await WithdrawRequestSuccessPopup.show(context);
        });
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Các mục mở rộng: trạng thái, khu vực, tuyến
  // ---------------------------------------------------------------------------

  Widget _buildOnboardingSection(
      ThemeData theme,
      DriverOnboardingStatusDto? onboarding,
      ) {
    return _buildExpandableTile(
      theme: theme,
      title: "Trạng thái tài khoản",
      icon: Icons.shield_rounded,
      expanded: _isOnboardingExpanded,
      onTap: () {
        setState(() {
          _isOnboardingExpanded = !_isOnboardingExpanded;
        });
      },
      child: onboarding == null
          ? Text(
        "Không có dữ liệu trạng thái tài khoản.",
        style: theme.textTheme.bodyMedium?.copyWith(
          color: Brand.inkMuted,
        ),
      )
          : Column(
        children: [
          _buildInfoCardRow(
            theme,
            "Trạng thái KYC",
            _mapKycStatusLabel(onboarding.kycStatusText),
            valueColor: _kycStatusColor(onboarding.kycStatus),
          ),
          _buildInfoCardRow(
            theme,
            "Đã đăng ký tuyến",
            onboarding.hasRegisteredRoute ? "Đã đăng ký" : "Chưa đăng ký",
          ),
          _buildInfoCardRow(
            theme,
            "Số tỉnh đã chọn",
            onboarding.selectedProvinceCount.toString(),
          ),
          _buildInfoCardRow(
            theme,
            "Có thể nhận chuyến",
            _boolToVietnamese(onboarding.canReceiveRide),
          ),
          _buildInfoCardRow(
            theme,
            "Hành động ưu tiên",
            _mapNextStepLabel(onboarding.nextStep),
            isLast: (onboarding.kycRejectReason ?? '').isEmpty,
          ),
          if ((onboarding.kycRejectReason ?? '').isNotEmpty)
            _buildInfoCardRow(
              theme,
              "Lý do từ chối KYC",
              onboarding.kycRejectReason!,
              isLast: true,
              valueColor: Brand.danger,
            ),
        ],
      ),
    );
  }

  Widget _buildSelectedProvincesSection(
      ThemeData theme,
      DriverProfileModel profile,
      ) {
    return _buildExpandableTile(
      theme: theme,
      title: "Khu vực hoạt động",
      icon: Icons.map_outlined,
      count: profile.selectedProvinces.length,
      expanded: _isSelectedProvincesExpanded,
      onTap: () {
        setState(() {
          _isSelectedProvincesExpanded = !_isSelectedProvincesExpanded;
        });
      },
      child: profile.selectedProvinces.isEmpty
          ? const DriverEmptyState(
        icon: Icons.place_outlined,
        title: "Chưa chọn tỉnh hoạt động",
        message:
        "Cập nhật khu vực để nhận nhiều chuyến hơn.",
      )
          : Wrap(
        spacing: 8,
        runSpacing: 8,
        children: profile.selectedProvinces
            .map(
              (item) => DriverPill(
            label: item.provinceName,
            icon: Icons.location_city_rounded,
          ),
        )
            .toList(),
      ),
    );
  }

  Widget _buildRoutesSection(ThemeData theme, DriverProfileModel profile) {
    return _buildExpandableTile(
      theme: theme,
      title: "Tuyến đã đăng ký",
      icon: Icons.route_rounded,
      count: profile.routes.length,
      expanded: _isRoutesExpanded,
      onTap: () {
        setState(() {
          _isRoutesExpanded = !_isRoutesExpanded;
        });
      },
      child: profile.routes.isEmpty
          ? const DriverEmptyState(
        icon: Icons.alt_route_rounded,
        title: "Chưa có tuyến nào",
        message:
        "Đăng ký tuyến để nhận chuyến phù hợp.",
      )
          : Column(
        children: profile.routes
            .map(
              (route) => Padding(
            padding: EdgeInsets.only(
              bottom: route == profile.routes.last ? 0 : 10,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Brand.b50,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Brand.navy.withValues(
                    alpha: 0.08,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    route.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Brand.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mã tuyến: ${route.code}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Brand.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${route.fromProvinceName} → ${route.toProvinceName}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Brand.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        )
            .toList(),
      ),
    );
  }

  /// Một mục mở rộng nằm trong thẻ thông tin (không có khung riêng).
  Widget _buildExpandableTile({
    required ThemeData theme,
    required String title,
    required IconData icon,
    required bool expanded,
    required VoidCallback onTap,
    required Widget child,
    int? count,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 11, 12, 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Brand.b50,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, color: Brand.navy, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Brand.ink,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (count != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Brand.b50,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Brand.line),
                          ),
                          child: Text(
                            count.toString(),
                            style: TextStyle(
                              color: Brand.navy,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Brand.navy,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox(width: double.infinity),
          secondChild: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: child,
          ),
          crossFadeState: expanded
              ? CrossFadeState.showSecond
              : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 240),
          sizeCurve: Curves.easeOutCubic,
        ),
      ],
    );
  }

  Widget _buildSettingsMenu(
      ThemeData theme,
      ProfileProvider provider,
      DriverProfileModel profile,
      ) {
    PopupMenuItem<_DriverSettingsAction> item(
        _DriverSettingsAction action,
        IconData icon,
        String label, {
          bool destructive = false,
        }) {
      final color = destructive ? Brand.danger : Brand.navy;
      return PopupMenuItem(
        value: action,
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(color: color)),
            ),
          ],
        ),
      );
    }

    return PopupMenuButton<_DriverSettingsAction>(
      tooltip: 'Cài đặt',
      icon: Icon(Icons.settings_rounded, color: Brand.navy),
      position: PopupMenuPosition.under,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      onSelected: (action) async {
        switch (action) {
          case _DriverSettingsAction.changeRoute:
            await _handleChangeRoute(provider);
            break;
          case _DriverSettingsAction.editProfile:
            final updated = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => DriverUpdateProfileScreen(profile: profile),
              ),
            );
            if (mounted && updated == true) await provider.loadProfile();
            break;
          case _DriverSettingsAction.changePassword:
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
            );
            break;
          case _DriverSettingsAction.privacy:
            await showUsageConsent(context);
            break;
          case _DriverSettingsAction.deleteAccount:
            _showDeleteDialog(context, theme, provider);
            break;
        }
      },
      itemBuilder: (_) => [
        item(_DriverSettingsAction.changeRoute, Icons.alt_route_rounded,
            'Thay đổi tuyến hoạt động'),
        item(_DriverSettingsAction.editProfile, Icons.edit_note_rounded,
            'Cập nhật thông tin tài xế'),
        item(_DriverSettingsAction.changePassword, Icons.lock_reset_rounded,
            'Đổi mật khẩu'),
        const PopupMenuDivider(),
        item(_DriverSettingsAction.privacy, Icons.privacy_tip_outlined,
            'Quyền riêng tư'),
        item(_DriverSettingsAction.deleteAccount, Icons.delete_outline_rounded,
            'Xoá tài khoản', destructive: true),
      ],
    );
  }

  Widget _buildInfoCardRow(
      ThemeData theme,
      String title,
      String value, {
        Color? valueColor,
        bool isLast = false,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Brand.lineSoft)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Brand.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: valueColor ?? Brand.ink,
                fontWeight: FontWeight.w800,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Hỗ trợ / Xoá tài khoản
  // ---------------------------------------------------------------------------

  void _showSupportDialog(BuildContext context, ProfileProvider provider) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: "Đóng",
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Brand.ink),
                  ),
                ),
                Text(
                  "Trung tâm hỗ trợ",
                  style: theme.textTheme.headlineSmall?.copyWith(fontSize: 24),
                ),
                const SizedBox(height: 8),
                Text(
                  "Chọn cách liên hệ.",
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Brand.inkMuted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 18),
                _buildSupportAction(
                  theme,
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Brand.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.phone_in_talk_rounded,
                      color: Brand.success,
                    ),
                  ),
                  title: "Gọi điện thoại hỗ trợ",
                  subtitle: supportPhone,
                  onTap: () async {
                    Navigator.pop(context);
                    await _handleCallSupport(provider);
                  },
                ),
                const SizedBox(height: 12),
                _buildSupportAction(
                  theme,
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      'lib/assets/icons/icons8-zalo-100.png',
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                    ),
                  ),
                  title: "Nhắn tin qua Zalo",
                  subtitle: "Hỗ trợ trực tuyến",
                  onTap: () async {
                    Navigator.pop(context);
                    await _handleOpenZalo(provider);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSupportAction(
      ThemeData theme, {
        required Widget leading,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
      }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Brand.b50,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Brand.line),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Brand.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Brand.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Brand.navy,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(
      BuildContext context,
      ThemeData theme,
      ProfileProvider provider,
      ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          "Xác nhận xoá tài khoản",
          style: TextStyle(
            color: Brand.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          "Bạn có chắc chắn muốn xoá tài khoản tài xế không? Tất cả dữ liệu về ví và lịch sử chuyến xe sẽ bị mất vĩnh viễn.",
          style: TextStyle(color: Brand.ink, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Quay lại"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _handleDeleteAccount(provider);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text("Xoá vĩnh viễn"),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Widget nhỏ dùng trong màn hình
// =============================================================================

/// Nhãn trạng thái nhỏ gọn trong thẻ đầu trang.
class _HeroChip extends StatelessWidget {
  const _HeroChip({
    required this.label,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nút nhanh (icon + nhãn) cạnh số dư: Nạp tiền / Rút tiền.
class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: Colors.white, size: 21),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ô lối tắt gọn: icon + tên.
class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Brand.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Brand.b50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: Brand.navy, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Brand.ink,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hiệu ứng xuất hiện (fade + trượt lên) cho các khối nội dung.
class _FadeSlideIn extends StatelessWidget {
  const _FadeSlideIn({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: reduce
          ? Duration.zero
          : Duration(milliseconds: 360 + index * 80),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }
}

// =============================================================================
// Nội dung dialog rút tiền
// =============================================================================

class ProfileWithdrawDialogContent extends StatefulWidget {
  final double currentWallet;
  final int driverId;

  const ProfileWithdrawDialogContent({
    super.key,
    required this.currentWallet,
    required this.driverId,
  });

  @override
  State<ProfileWithdrawDialogContent> createState() =>
      _ProfileWithdrawDialogContentState();
}

class _ProfileWithdrawDialogContentState
    extends State<ProfileWithdrawDialogContent> {
  final _amountController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _accountNameController = TextEditingController();

  String? _selectedBankCode;
  String? _selectedBankName;
  String? _selectedBankShortName;

  List<dynamic> _banks = [];
  List<dynamic> _filteredBanks = [];

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fetchBanks();
  }

  Future<void> _fetchBanks() async {
    try {
      final res = await ApiService.getBanks();
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body["code"] == "00") {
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
    final amountText = _amountController.text.replaceAll(',', '');
    final amount = int.tryParse(amountText) ?? 0;

    if (amount <= 0 || amount > widget.currentWallet) return;
    if (_selectedBankCode == null) return;

    _submitWithdraw(amount);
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
        bankCode: _selectedBankCode!,
        bankName: _selectedBankName!,
        accountNumber: _accountNumberController.text,
        accountName: _accountNameController.text.toUpperCase(),
      );

      if (!mounted) return;

      if (res.statusCode == 200) {
        Navigator.pop(context, true);
        return;
      }

      String message = "Không thể gửi yêu cầu rút tiền.";
      try {
        final body = jsonDecode(res.body);
        message = body['message']?.toString() ?? message;
      } catch (_) {}

      await WithdrawRequestFailedPopup.show(context, message: message);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Brand.b50,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Brand.navy.withValues(alpha: 0.12),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Số dư khả dụng",
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Brand.inkMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "${NumberFormat('#,###').format(widget.currentWallet.round())} đ",
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Brand.navy,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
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
              fillColor: const Color(0x1A041565),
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
          InkWell(
            onTap: () => _showBankPicker(context),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: "Ngân hàng",
                labelStyle: const TextStyle(color: Brand.inkMuted),
                prefixIcon: const Icon(Icons.account_balance_rounded),
                filled: true,
                fillColor: const Color(0x1A041565),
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
              fillColor: const Color(0x1A041565),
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
              fillColor: const Color(0x1A041565),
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
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _confirmWithdraw,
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