import 'dart:async';
import '../../services/firebase_notification_service.dart';
import '../../features/driver_location/driver_gps_tracker.dart';
import '../../features/driver_location/driver_location_tile.dart';

import 'package:beludriver_app/services/token_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/driver/driver_profile_model.dart';
import '../../providers/home_provider.dart';
import '../../providers/driver/deposit_provider.dart';
import '../../providers/driver/driver_announcement_provider.dart';
import 'withdraw_dialog.dart';
import '../../services/client_usage.dart';
import '../../widgets/driver_ui.dart';
import '../../widgets/home_notice.dart';
import '../chat_to_order/chat_group_list_screen.dart';
import '../kyc/kyc_deposit_requirement_popup.dart';
import '../kyc/kyc_popup.dart';
import '../popup_list/withdraw_request_success_popup.dart';
import 'activity_history.dart';
import 'driver_booking_screen.dart';
import 'driver_profile.dart';
import 'recieve_order_screen.dart';

import '../../providers/kyc/kyc_provider.dart';
import '../../providers/routes/register_route_provider.dart';
import '../register_route/register_route_popup.dart';
import '../../ui/ui.dart';
export 'withdraw_dialog.dart' show WithdrawDialogContent;

///test màn hình facedetection

class DriverHomeScreen extends StatelessWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DriverAnnouncementProvider()..start()),
        ChangeNotifierProvider(lazy: false, create: (_) => ClientUsage()..start()),
        ChangeNotifierProvider(create: (_) => HomeProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => DepositProvider()),
      ],
      child: const _DriverHomeView(),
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

class _DriverHomeView extends StatefulWidget {
  const _DriverHomeView();

  @override
  State<_DriverHomeView> createState() => _DriverHomeViewState();
}

class _DriverHomeViewState extends State<_DriverHomeView> {
  int _currentIndex = 2;
  bool _didTryShowPopup = false;
  int _activityScreenSeed = 0;
  int _initialActivityTab = 0;

  static const String _depositPopupShownKey =
      'hasShownKycDepositRequirementPopup';
  static const num _requiredDepositAmount = 100000;

  @override
  void initState() {
    super.initState();
    FirebaseNotificationService.reminders.addListener(_openReminder);
    _openReminder();
    unawaited(DriverGpsTracker.instance.restore());
  }

  void _openReminder() {
    if (FirebaseNotificationService.reminders.value == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final batch = FirebaseNotificationService.reminders.take();
      if (batch == null) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/broker-reminder'),
        builder: (routeContext) => RecieveOrderScreen(
          reminderBatch: batch,
          onShowAll: () {
            Navigator.of(routeContext).pop();
            if (mounted) {
              unawaited(_handleNavigationRequest(0, context.read<HomeProvider>()));
            }
          },
          onReceiveSuccessNavigateToActivity: () {
            Navigator.of(routeContext).pop();
            if (mounted) _navigateToActivityTab(0);
          },
        ),
      ));
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    FirebaseNotificationService.reminders.removeListener(_openReminder);
    unawaited(DriverGpsTracker.instance.stop(disableServer: false));
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tryShowOnboardingPopup();
  }

  // TODO: Bật lại khi cần — tạm vô hiệu hoá popup ký quỹ
  Future<void> _showDepositRequirementPopupIfNeeded(
    HomeProvider provider,
  ) async {
    return; // DISABLED

    // ignore: dead_code
    final prefs = await SharedPreferences.getInstance();
    final hasShown = prefs.getBool(_depositPopupShownKey) ?? false;

    final kycStatus = provider.kycStatus;
    final wallet = provider.profile?.wallet ?? 0;
    final shouldShowDepositPopup = kycStatus != 2 && wallet == 0;

    debugPrint('[HOME] depositPopup.hasShown = $hasShown');
    debugPrint('[HOME] depositPopup.kycStatus = $kycStatus');
    debugPrint('[HOME] depositPopup.wallet = $wallet');
    debugPrint(
      '[HOME] depositPopup.shouldShowDepositPopup = $shouldShowDepositPopup',
    );

    if (hasShown || !shouldShowDepositPopup || !mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const KycDepositRequirementPopup(amount: _requiredDepositAmount),
    );

    await prefs.setBool(_depositPopupShownKey, true);
    debugPrint('[HOME] Deposit requirement popup marked as shown');
  }

  Future<void> _tryShowOnboardingPopup() async {
    if (_didTryShowPopup) return;

    final homeProvider = context.read<HomeProvider>();

    if (!homeProvider.hasCheckedKycPopup) return;
    if (homeProvider.isLoadingProfile) return;
    if (homeProvider.isLoadingOnboardingStatus) return;
    if (homeProvider.profile == null) return;
    if (!mounted) return;

    _didTryShowPopup = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      // 1. Chưa đăng ký tuyến -> show popup đăng ký tuyến trước
      if (homeProvider.shouldShowRegisterRoutePopup) {
        debugPrint("[HOME] Opening Register Route popup...");

        final routeRegistered = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => RegisterRouteProvider(),
            child: const RegisterRoutePopup(),
          ),
        );

        await homeProvider.markRegisterRoutePopupShown();
        await homeProvider.refreshProfile();

        if (!mounted) return;

        final updatedProvider = context.read<HomeProvider>();

        // Nếu vừa đăng ký tuyến xong và cần KYC thì show tiếp KYC
        if (routeRegistered == true && updatedProvider.shouldShowKycPopup) {
          debugPrint("[HOME] Register route done -> Opening KYC popup...");

          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => ChangeNotifierProvider(
              create: (_) => KycProvider(),
              child: const KycPopup(),
            ),
          );

          await updatedProvider.markKycPopupShown();
          await updatedProvider.refreshProfile();
        }

        if (!mounted) return;

        await _showDepositRequirementPopupIfNeeded(
          context.read<HomeProvider>(),
        );
        return;
      }

      // 2. Đã có tuyến rồi, nếu cần thì show KYC
      if (homeProvider.shouldShowKycPopup) {
        debugPrint("[HOME] Opening KYC popup...");

        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => KycProvider(),
            child: const KycPopup(),
          ),
        );

        await homeProvider.markKycPopupShown();
        await homeProvider.refreshProfile();

        if (!mounted) return;

        await _showDepositRequirementPopupIfNeeded(
          context.read<HomeProvider>(),
        );
        return;
      }

      // 3. Không cần route/KYC popup nữa -> check popup ký quỹ
      await _showDepositRequirementPopupIfNeeded(homeProvider);
    });
  }

  Future<void> _showKycRequiredDialog() async {
    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Chưa thể nhận đơn"),
        content: const Text(
          "Tài khoản của bạn cần được duyệt KYC trước khi vào màn hình Nhận đơn.",
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Brand.navy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 4,
            ),
            child: const Text("Tôi đã hiểu"),
          ),
        ],
      ),
    );
  }

  Future<void> _handleNavigationRequest(
    int index,
    HomeProvider homeProvider,
  ) async {
    final isReceiveOrderTab = index == 0;
    final isKycApproved = homeProvider.kycStatus == 2;

    if (isReceiveOrderTab && !isKycApproved) {
      await _showKycRequiredDialog();
      return;
    }

    if (!mounted) return;
    setState(() => _currentIndex = index);
    if (index == 2) unawaited(context.read<DriverAnnouncementProvider>().refresh());
  }


  void _navigateToActivityTab(int tab) {
    if (!mounted) return;
    setState(() {
      _activityScreenSeed++;
      _initialActivityTab = tab;
      _currentIndex = 3;
    });
  }


  BottomNavigationBarItem _buildNavigationItem(
    int index,
    IconData icon,
    String label, {
    bool showKycAlert = false,
  }) {
    final selected = _currentIndex == index;
    final duration = MediaQuery.of(context).disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return BottomNavigationBarItem(
      label: label,
      icon: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: 52,
              height: 40,
              decoration: BoxDecoration(
                color: selected ? Brand.navy : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: selected
                    ? const [
                        BoxShadow(
                          color: Color(0x33041565),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ]
                    : const [],
              ),
              child: AnimatedScale(
                scale: selected ? 1.08 : 1,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  icon,
                  size: 25,
                  color: selected ? Colors.white : Brand.inkSubtle,
                ),
              ),
            ),
            if (showKycAlert)
              Positioned(
                top: -2,
                right: -1,
                child: Semantics(
                  label: 'Hồ sơ cần hoàn thiện',
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Brand.danger,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Center(
                      child: Text(
                        '!',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final homeProvider = context.watch<HomeProvider>();
    final bottomNavigationIndex = _currentIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _tryShowOnboardingPopup();
      }
    });

    final List<Widget> screens = [
      RecieveOrderScreen(
        onReceiveSuccessNavigateToActivity: () => _navigateToActivityTab(0),
      ),
      DriverBookingScreen(onGoToPushedOrdersTab: () => _navigateToActivityTab(2)),
      _HomeDashboard(
        profile: homeProvider.profile,
        isLoading: homeProvider.isLoadingProfile,
        homeProvider: homeProvider,
        onNavigate: (index) => _handleNavigationRequest(index, homeProvider),
        onRefreshProfile: homeProvider.refreshProfile,
      ),
      ActivityScreen(
        key: ValueKey('activity_$_activityScreenSeed'),
        initialTabIndex: _initialActivityTab,
      ),
      const DriverProfileScreen(),
    ];

    return Scaffold(
      extendBody: true,
      appBar: _currentIndex == 2
          ? _buildCustomAppBar(
              theme,
              homeProvider.profile,
              homeProvider.isLoadingProfile,
            )
          : null,
      body: _currentIndex == 2
          ? Column(children: [
              Consumer<DriverAnnouncementProvider>(builder: (context, provider, _) {
                final notice = provider.announcement;
                return HomeNotice(
                  text: notice.text,
                  linkText: notice.linkText,
                  link: notice.link,
                  useTopSafeArea: false,
                );
              }),
              const DriverLocationTile(),
              Expanded(child: screens[_currentIndex]),
            ])
          : AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.dark, child: screens[_currentIndex]),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          boxShadow: [
            BoxShadow(color: Color(0x14041565), blurRadius: 16, offset: Offset(0, -4)),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: bottomNavigationIndex,
          onTap: (index) => _handleNavigationRequest(index, homeProvider),
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          elevation: 0,
          selectedItemColor: Brand.navy,
          unselectedItemColor: Brand.inkSubtle,
          selectedFontSize: 12,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          items: [
            _buildNavigationItem(0, Icons.assignment_turned_in_rounded, 'Nhận đơn'),
            _buildNavigationItem(1, Icons.upload_file_rounded, 'Đẩy đơn'),
            _buildNavigationItem(2, Icons.home_rounded, 'Trang chủ'),
            _buildNavigationItem(3, Icons.access_time_rounded, 'Hoạt động'),
            _buildNavigationItem(4, Icons.person_rounded, 'Cá nhân',
                showKycAlert: homeProvider.kycStatus != 2),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildCustomAppBar(
    ThemeData theme,
    DriverProfileModel? profile,
    bool isLoadingProfile,
  ) {
    return AppBar(
      toolbarHeight: 95,
      backgroundColor: Brand.navy,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      title: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white,
            foregroundImage: (profile != null && profile.avatarUrl.isNotEmpty)
                ? NetworkImage(profile.avatarUrl)
                : null,
            child: (profile == null || profile.avatarUrl.isEmpty)
                ? const Icon(Icons.person, size: 26, color: Brand.navy)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isLoadingProfile
                      ? "Đang tải..."
                      : (profile?.fullName ?? "Tài xế"),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Chúc bạn một ngày làm việc an toàn ",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Brand.b200,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeDashboard extends StatelessWidget {
  final DriverProfileModel? profile;
  final bool isLoading;
  final HomeProvider homeProvider;
  final Function(int) onNavigate;
  final Future<void> Function() onRefreshProfile;

  const _HomeDashboard({
    required this.profile,
    required this.isLoading,
    required this.homeProvider,
    required this.onNavigate,
    required this.onRefreshProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wallet = profile?.wallet ?? 0;
    final routeCount = profile?.routes.length ?? 0;
    final canReceiveRide =
        homeProvider.onboardingStatus?.canReceiveRide ?? false;

    return RefreshIndicator(
      onRefresh: onRefreshProfile,
      color: Brand.navy,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroCard(context, wallet, routeCount, canReceiveRide),
            const SizedBox(height: 16),
            if (!canReceiveRide || !homeProvider.hasRegisteredRoute) ...[
              _buildStatusBanner(context),
              const SizedBox(height: 16),
            ],
            BrandCard(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
              child: Row(children: [
                _quick(Icons.forum_rounded, 'Nhóm chat', () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DriverChatGroupListScreen()),
                    )),
                _quick(Icons.add_card_rounded, 'Nạp ví', () => _showDepositDialog(context, theme)),
                _quick(Icons.payments_outlined, 'Rút tiền', () => _showWithdrawDialog(context)),
              ]),
            ),
            if (profile != null && profile!.routes.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionHeader('Tuyến của bạn'),
              BrandCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final route in profile!.routes.take(5)) ...[
                    if (route != profile!.routes.first) const Divider(height: 1, indent: 64),
                    ListTile(
                      leading: const IconTile(Icons.route_rounded, size: 40),
                      title: Text('${route.fromProvinceName} → ${route.toProvinceName}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    ),
                  ],
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quick(IconData icon, String label, VoidCallback onTap) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              IconTile(icon, size: 46, radius: 15),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        ),
      );

  Widget _buildHeroCard(
    BuildContext context,
    double wallet,
    int routeCount,
    bool canReceiveRide,
  ) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Brand.navy, Brand.b700],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0x1A041565),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isLoading ? "Đang tải hồ sơ..." : "Sẵn sàng làm việc?",
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Brand.b200,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      canReceiveRide ? "Sẵn sàng nhận đơn" : "Chưa thể nhận đơn",
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              DriverPill(
                label: homeProvider.kycStatusTextSafe,
                icon: canReceiveRide
                    ? Icons.verified_rounded
                    : Icons.pending_actions_rounded,
                color: canReceiveRide
                    ? const Color(0xFF4ADE80)
                    : Brand.lane,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: DriverStatTile(
                  label: "Ví ký quỹ",
                  value: "${NumberFormat.decimalPattern('vi').format(wallet)} đ",
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DriverStatTile(
                  label: "Ví lương thưởng",
                  value: "${NumberFormat.decimalPattern('vi').format(profile?.rewardWallet ?? 0)} đ",
                  icon: Icons.workspace_premium_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Tuyến đã đăng ký · $routeCount', style: const TextStyle(color: Brand.b200)),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(BuildContext context) {

    String message;
    if (!homeProvider.hasRegisteredRoute) {
      message = "Bạn cần đăng ký tuyến trước khi bắt đầu nhận chuyến.";
    } else if (homeProvider.kycPendingReview) {
      message =
          "Hồ sơ KYC đang chờ duyệt.";
    } else if (homeProvider.kycStatus == 3) {
      message =
          "Hồ sơ KYC cần bổ sung.";
    } else {
      message =
          "Tài khoản chưa đủ điều kiện nhận đơn.";
    }

    return InfoBanner(
      '$message\nTiếp theo: ${homeProvider.nextStepLabel}',
      tone: Tone.warning,
      icon: Icons.flag_rounded,
    );
  }

  void _showDepositDialog(BuildContext parentContext, ThemeData theme) {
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
                    "Nạp tiền vào ví ký quỹ",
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
    DepositProvider depositProvider,
  ) async {
    if (!parentContext.mounted) return;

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
      await onRefreshProfile();
    });
  }

  void _showWithdrawDialog(BuildContext context) {
    if (profile == null) return;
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
        content: WithdrawDialogContent(
          currentWallet: profile!.wallet,
          rewardWallet: profile!.rewardWallet,
          driverId: profile!.id,
        ),
      ),
    ).then((value) {
      if (value == true) {
        onRefreshProfile().then((_) async {
          if (!context.mounted) return;
          await WithdrawRequestSuccessPopup.show(context);
        });
      }
    });
  }
}
