import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'driver/driver_terms.dart';

class TermsScreen extends StatefulWidget {
  const TermsScreen({super.key});

  @override
  State<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends State<TermsScreen> {
  static final _linkPattern = RegExp(
    driverTermsLinks.keys.map(RegExp.escape).join('|'),
  );

  late final _links = {
    for (final link in driverTermsLinks.entries)
      link.key: TapGestureRecognizer()..onTap = () => _openLink(link.value),
  };

  @override
  void dispose() {
    for (final recognizer in _links.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  Future<void> _openLink(String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } on PlatformException {
      // The device may have no browser or email app available.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Không mở được liên kết trên thiết bị này.'),
      ),
    );
  }

  Widget _paragraph(String text, ThemeData theme) {
    final spans = <TextSpan>[];
    var start = 0;
    for (final match in _linkPattern.allMatches(text)) {
      final label = match.group(0)!;
      spans.add(TextSpan(text: text.substring(start, match.start)));
      spans.add(
        TextSpan(
          text: label,
          recognizer: _links[label],
          style: TextStyle(
            color: theme.colorScheme.primary,
            decoration: TextDecoration.underline,
          ),
        ),
      );
      start = match.end;
    }
    spans.add(TextSpan(text: text.substring(start)));
    return Text.rich(
      TextSpan(children: spans),
      style: theme.textTheme.bodyLarge,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(title: const Text('Điều khoản sử dụng')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SelectionArea(
                child: Scrollbar(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    children: [
                      Text(driverTermsApp, style: text.titleMedium),
                      const SizedBox(height: 8),
                      Text(driverTermsTitle, style: text.headlineSmall),
                      const SizedBox(height: 12),
                      Text(driverTermsVersion, style: text.bodyMedium),
                      const SizedBox(height: 4),
                      Text(driverTermsEffectiveDate, style: text.bodyMedium),
                      for (final article in driverTermsArticles.entries) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: Text(article.key, style: text.titleLarge),
                        ),
                        for (final paragraph in article.value)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _paragraph(paragraph, theme),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Quay lại đăng ký'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
