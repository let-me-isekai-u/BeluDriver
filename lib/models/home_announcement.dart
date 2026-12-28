class HomeAnnouncement {
  const HomeAnnouncement.empty() : text = '', linkText = null, link = null;
  const HomeAnnouncement._(this.text, this.linkText, this.link);

  final String text;
  final String? linkText;
  final Uri? link;

  factory HomeAnnouncement.parse(
    String text,
    Object? rawLabel,
    Object? rawUrl,
  ) {
    final label = rawLabel is String ? rawLabel.trim() : '';
    final url = rawUrl is String ? rawUrl.trim() : '';
    final uri = Uri.tryParse(url);
    final valid =
        label.isNotEmpty &&
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        !uri.authority.contains('@') &&
        !RegExp(r'[\s\\\x00-\x1F\x7F]').hasMatch(url);
    return HomeAnnouncement._(
      text.trim(),
      valid ? label : null,
      valid ? uri : null,
    );
  }

  factory HomeAnnouncement.fromJson(Map<String, dynamic> json) =>
      HomeAnnouncement.parse(
        json['text'] as String,
        json['linkText'],
        json['linkUrl'],
      );

  Map<String, String?> toJson() => {
    'text': text,
    'linkText': linkText,
    'linkUrl': link?.toString(),
  };
}
