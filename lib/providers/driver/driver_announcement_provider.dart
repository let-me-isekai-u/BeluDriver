import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/api_config.dart';
import '../../models/home_announcement.dart';

class DriverAnnouncementProvider extends ChangeNotifier
    with WidgetsBindingObserver {
  DriverAnnouncementProvider({http.Client? client})
    : _client = client ?? http.Client();

  static const _key = 'driver_home_notice_v1:$apiOrigin';
  final http.Client _client;
  Timer? _timer;
  int? _version;
  bool _loading = false;
  bool _disposed = false;
  HomeAnnouncement announcement = const HomeAnnouncement.empty();

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_key);
      if (!_disposed && cached != null && _version == null) {
        announcement = HomeAnnouncement.fromJson(
          jsonDecode(cached) as Map<String, dynamic>,
        );
        if (announcement.text.isNotEmpty) notifyListeners();
      }
    } catch (_) {
      // The server can still supply the announcement if storage is unavailable.
    }
    if (_disposed) return;
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) _schedule();
    await refresh();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _schedule();
      unawaited(refresh());
    }
  }

  Future<void> refresh() async {
    if (_disposed || _loading) return;
    _loading = true;
    try {
      final response = await _client
          .get(Uri.parse('$apiOrigin/api/v2/booking-controls'))
          .timeout(const Duration(seconds: 8));
      if (_disposed || response.statusCode != 200) return;
      final payload =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final version = payload['version'] as int;
      if (version == _version) return;
      final settings = payload['settings'] as Map<String, dynamic>;
      final enabled = settings['driverNoticeEnabled'] as bool? ?? false;
      final text = enabled ? (settings['driverNotice'] as String).trim() : '';
      if (enabled && text.isEmpty) return;
      announcement = enabled
          ? HomeAnnouncement.parse(
              text,
              settings['driverNoticeLinkText'],
              settings['driverNoticeLinkUrl'],
            )
          : const HomeAnnouncement.empty();
      notifyListeners();
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      if (await prefs.setString(_key, jsonEncode(announcement.toJson()))) {
        _version = version;
      }
    } catch (_) {
      // Keep the last known announcement during connection failures.
    } finally {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _client.close();
    super.dispose();
  }
}
