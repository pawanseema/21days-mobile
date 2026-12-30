import 'package:flutter/material.dart';

import '../models/site_notice.dart';
import '../services/notices_service.dart';
import '../theme/app_theme.dart';

/// Floating top strip from `GET /api/notices`. Single Dismiss control.
class SiteNoticeBanner extends StatefulWidget {
  const SiteNoticeBanner({super.key, this.noticesService});

  final NoticesService? noticesService;

  @override
  State<SiteNoticeBanner> createState() => _SiteNoticeBannerState();
}

class _SiteNoticeBannerState extends State<SiteNoticeBanner> {
  late final NoticesService _service;
  late final bool _ownsService;
  List<SiteNotice> _notices = const [];
  Set<String> _dismissed = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.noticesService == null;
    _service = widget.noticesService ?? NoticesService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
    });
  }

  Future<void> _load() async {
    try {
      final notices = await _service.fetchActiveNotices();
      final dismissed = await _service.pruneAndStore(
        notices.map((notice) => notice.id),
      );
      if (!mounted) return;
      setState(() {
        _notices = notices;
        _dismissed = dismissed.toSet();
        _loaded = true;
      });
    } catch (e) {
      debugPrint('SiteNoticeBanner load failed: $e');
      if (!mounted) return;
      setState(() {
        _notices = const [];
        _loaded = true;
      });
    }
  }

  SiteNotice? get _visible {
    if (!_loaded) return null;
    for (final notice in _notices) {
      if (!_dismissed.contains(notice.id)) return notice;
    }
    return null;
  }

  String _text(SiteNotice notice) {
    final title = notice.title.trim();
    final body = notice.body.trim();
    if (title.isNotEmpty && body.isNotEmpty) return '$title - $body';
    return title.isNotEmpty ? title : body;
  }

  Future<void> _dismiss(SiteNotice notice) async {
    await _service.dismiss(notice.id);
    final pruned = await _service.pruneAndStore(_notices.map((n) => n.id));
    if (!mounted) return;
    setState(() => _dismissed = pruned.toSet());
  }

  @override
  void dispose() {
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notice = _visible;
    if (notice == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colors = context.colors;

    return Material(
      color: colors.accent,
      elevation: 3,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 72),
                child: Text(
                  _text(notice),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize:
                        (theme.textTheme.bodyMedium?.fontSize ?? 14) * 1.1875,
                    height: 1.35,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                child: TextButton(
                  onPressed: () => _dismiss(notice),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    textStyle: const TextStyle(fontSize: 13),
                  ),
                  child: const Text('Dismiss'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
