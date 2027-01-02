import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../ui/brand.dart';

class HomeNotice extends StatelessWidget {
  const HomeNotice({
    super.key,
    required this.text,
    this.linkText,
    this.link,
    this.useTopSafeArea = true,
  });
  final String text;
  final String? linkText;
  final Uri? link;
  final bool useTopSafeArea;

  bool get hasLink => link != null && linkText != null;

  Future<void> _openLink(BuildContext context) async {
    try {
      if (await launchUrl(link!, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // A browser may not be available on this device.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Không thể mở liên kết.')));
  }

  void _showNotice(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Thông báo'),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Đóng'),
          ),
          if (hasLink)
            TextButton(
              onPressed: () => _openLink(context),
              child: Text(linkText!),
            ),
        ],
      ),
    );
  }

  Widget _linkButton(BuildContext context) => TextButton(
    onPressed: () => _openLink(context),
    style: TextButton.styleFrom(
      foregroundColor: Brand.navy,
      backgroundColor: Brand.lane300,
      minimumSize: const Size(48, 34),
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: const EdgeInsets.only(left: 12, right: 7, top: 7, bottom: 7),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(
        fontFamily: Brand.font,
        fontSize: 13,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(linkText!, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const SizedBox(width: 2),
        const Icon(Icons.chevron_right_rounded, size: 18),
      ],
    ),
  );

  Widget _message(BuildContext context, {required bool stacked}) => InkWell(
    onTap: () => _showNotice(context),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          stacked ? 20 : 12,
          stacked ? 0 : 10,
        ),
        child: Row(
          children: [
            const Icon(Icons.campaign_rounded, size: 24, color: Brand.navy),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: Brand.font,
                  fontSize: 14,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: Brand.navy,
                ),
              ),
            ),
            if (!hasLink)
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: Brand.navy,
              ),
          ],
        ),
      ),
    ),
  );

  Widget _linkedBanner(BuildContext context, BoxConstraints constraints) {
    // Let the action wrap below the message instead of scaling down the type.
    final stacked =
        constraints.maxWidth <
        360 * (MediaQuery.textScalerOf(context).scale(14) / 14);
    final message = _message(context, stacked: stacked);
    if (stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          message,
          Padding(
            padding: const EdgeInsets.only(left: 56, right: 16, bottom: 4),
            child: _linkButton(context),
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: message),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.38),
          child: _linkButton(context),
        ),
        const SizedBox(width: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Material(
      color: Brand.warning50,
      child: SafeArea(
        top: useTopSafeArea,
        bottom: false,
        child: hasLink
            ? LayoutBuilder(builder: _linkedBanner)
            : _message(context, stacked: false),
      ),
    );
  }
}
