/// One banner from `GET /api/notices`.
class SiteNotice {
  const SiteNotice({
    required this.id,
    required this.title,
    required this.body,
    this.cta,
    this.ctaLabel,
  });

  final String id;
  final String title;
  final String body;
  final String? cta;
  final String? ctaLabel;

  factory SiteNotice.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString().trim();
    final title = (json['title'] ?? '').toString().trim();
    final body = (json['body'] ?? '').toString().trim();
    final ctaRaw = (json['cta'] ?? '').toString().trim().toLowerCase();
    const allowed = {'live', 'explore', 'recordings', 'wisdom'};
    final label = (json['cta_label'] ?? '').toString().trim();
    return SiteNotice(
      id: id,
      title: title,
      body: body,
      cta: allowed.contains(ctaRaw) ? ctaRaw : null,
      ctaLabel: label.isEmpty ? null : label,
    );
  }
}

/// Keep dismissed ids that still appear on the server.
List<String> pruneDismissedNoticeIds(
  Iterable<String> dismissed,
  Iterable<String> currentIds,
) {
  final current = currentIds.toSet();
  return dismissed.where(current.contains).toList(growable: false);
}
