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

  Widget _linkButton(BuildContext context) => TextButton(
    onPressed: () => _openLink(context),
    style: TextButton.styleFrom(
      foregroundColor: Brand.navy,
      alignment: Alignment.centerLeft,
      textStyle: const TextStyle(
        fontWeight: FontWeight.w700,
        decoration: TextDecoration.underline,
      ),
    ),
    child: Text(linkText!),
  );

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final title = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Brand.navy,
      ),
    );
    final fitShortLine =
        text.length <= 42 && MediaQuery.textScalerOf(context).scale(13) <= 13;
    final banner = InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Thông báo'),
          content: hasLink
              ? Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '$text '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.middle,
                        child: _linkButton(context),
                      ),
                    ],
                  ),
                )
              : Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Đóng'),
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            const Icon(Icons.campaign_rounded, size: 21, color: Brand.navy),
            const SizedBox(width: 8),
            Expanded(
              child: fitShortLine
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: title,
                    )
                  : title,
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Brand.navy,
            ),
          ],
        ),
      ),
    );
    return Material(
      color: Brand.lane300,
      child: SafeArea(
        top: useTopSafeArea,
        bottom: false,
        child: hasLink
            ? Row(
                children: [
                  Expanded(child: banner),
                  Flexible(child: _linkButton(context)),
                ],
              )
            : banner,
      ),
    );
  }
}
