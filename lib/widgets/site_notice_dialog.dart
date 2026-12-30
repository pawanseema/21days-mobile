import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/site_notice.dart';
import '../services/notices_service.dart';
import '../theme/app_theme.dart';

/// One-time dialog from `GET /api/notices` on iPhone, Android, and other
/// native targets. Website uses its own in-flow banner.
///
/// Dismiss persists the id. The top-right X (or a tap outside) only hides
/// this session; the next app open shows it again.
class SiteNoticeDialog extends StatefulWidget {
  const SiteNoticeDialog({
    super.key,
    required this.child,
    this.noticesService,
  });

  final Widget child;
  final NoticesService? noticesService;

  @override
  State<SiteNoticeDialog> createState() => _SiteNoticeDialogState();
}

class _SiteNoticeDialogState extends State<SiteNoticeDialog> {
  late final NoticesService _service;
  late final bool _ownsService;
  bool _started = false;
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    _ownsService = widget.noticesService == null;
    _service = widget.noticesService ?? NoticesService();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShow();
    });
  }

  Future<void> _maybeShow() async {
    if (_started || kIsWeb) return;
    _started = true;
    try {
      final notices = await _service.fetchActiveNotices();
      var dismissed = (await _service.pruneAndStore(
        notices.map((notice) => notice.id),
      )).toSet();
      while (mounted) {
        SiteNotice? notice;
        for (final candidate in notices) {
          if (!dismissed.contains(candidate.id)) {
            notice = candidate;
            break;
          }
        }
        if (notice == null) return;
        await _waitUntilRouteCurrent();
        if (!mounted) return;
        final shown = notice;
        final dismissedPermanently = await showDialog<bool>(
          context: context,
          barrierDismissible: true,
          builder: (dialogContext) => _NoticeCard(notice: shown),
        );
        if (!mounted) return;
        if (dismissedPermanently != true) return;
        await _service.dismiss(shown.id);
        dismissed = (await _service.pruneAndStore(
          notices.map((n) => n.id),
        )).toSet();
      }
    } catch (e) {
      debugPrint('SiteNoticeDialog load failed: $e');
      if (_attempts < 2 && mounted) {
        _attempts += 1;
        _started = false;
        await Future<void>.delayed(const Duration(seconds: 2));
        if (mounted) await _maybeShow();
      }
    }
  }

  /// Let a store-update dialog finish first so two alerts are not stacked.
  Future<void> _waitUntilRouteCurrent() async {
    for (var i = 0; i < 50; i++) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null || route.isCurrent) return;
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }

  @override
  void dispose() {
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice});

  final SiteNotice notice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final titleStyle = theme.textTheme.titleLarge?.copyWith(
      color: colors.ink,
      fontWeight: FontWeight.w700,
      fontSize: (theme.textTheme.titleLarge?.fontSize ?? 20) * 1.15 * 0.75,
      height: 1.25,
    );
    final bodyStyle = theme.textTheme.bodyLarge?.copyWith(
      color: colors.ink,
      fontWeight: FontWeight.w500,
      fontSize: (theme.textTheme.bodyLarge?.fontSize ?? 16) * 1.2 * 0.75,
      height: 1.3,
    );

    return Dialog(
      backgroundColor:
          Color.lerp(colors.bannerYellow, Colors.white, 0.5) ?? Colors.white,
      elevation: 6,
      insetPadding: const EdgeInsets.symmetric(horizontal: 44, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: Text(notice.title, style: titleStyle),
                ),
                if (notice.body.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(notice.body, style: bodyStyle),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    child: const Text('Dismiss'),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              iconSize: 18,
              color: colors.ink,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => Navigator.pop(context, false),
            ),
          ),
        ],
      ),
    );
  }
}
