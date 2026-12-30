import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/year_recordings.dart';
import '../../providers/recordings_provider.dart';
import '../../providers/search_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/layout_breakpoints.dart';
import '../resources/video_player_screen.dart';

/// Recordings tab — year playlist sliced into collapsible sessions.
class RecordingsScreen extends StatefulWidget {
  const RecordingsScreen({super.key});

  @override
  State<RecordingsScreen> createState() => _RecordingsScreenState();
}

class _RecordingsScreenState extends State<RecordingsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RecordingsProvider>().ensureLoaded();
    });
  }

  void _openVideo(
    BuildContext context,
    RecordingSession session,
    SessionVideo video,
  ) {
    final showResultDebug =
        context.read<SearchProvider>().uiConfig.showResultDebug;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VideoPlayerScreen(
          result: video.toRecordingResult(sessionLabel: session.label),
          showResultDebug: showResultDebug,
        ),
      ),
    );
  }

  Widget _loadingBody(BuildContext context, RecordingsProvider state) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          if (state.loadingHint != null) ...[
            const SizedBox(height: 16),
            Text(
              state.loadingHint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<RecordingsProvider>();
    final theme = Theme.of(context);

    if (!state.hasAttemptedLoad ||
        (state.isLoading && state.years.isEmpty)) {
      return Center(child: _loadingBody(context, state));
    }

    final year = state.year;
    final sessions = <RecordingSession>[...?year?.sessions];
    sessions.sort((a, b) {
      final aKey =
          a.startsAt ?? a.endsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bKey =
          b.startsAt ?? b.endsAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bKey.compareTo(aKey);
    });

    final heading = () {
      if (year != null && year.title.isNotEmpty) return year.title;
      for (final option in state.years) {
        if (option.year == state.selectedYear && option.title.isNotEmpty) {
          return option.title;
        }
      }
      if (state.selectedYear != null) return '${state.selectedYear} recordings';
      return 'Recordings';
    }();

    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (state.years.isNotEmpty) ...[
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < state.years.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          _YearTab(
                            label: '${state.years[i].year}',
                            selected:
                                state.years[i].year == state.selectedYear,
                            onTap: () =>
                                state.selectYear(state.years[i].year),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
          ],
          Text(
            heading,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Open a session to browse its recordings. Tap a row to play in the app.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          if (state.isLoading)
            _loadingBody(context, state)
          else if (state.error != null && year == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.error!,
                    style: theme.textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: state.refresh,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            )
          else if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                'No recordings are configured yet.',
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final session in sessions)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SessionTile(
                  session: session,
                  onVideoTap: (video) => _openVideo(context, session, video),
                ),
              ),
        ],
      ),
    );
  }
}

class _YearTab extends StatelessWidget {
  const _YearTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelLarge;
    return Material(
      color: selected ? context.colors.ink : context.colors.listPanel,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? context.colors.ink : context.colors.mist,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10.8, vertical: 3.6),
          child: Text(
            label,
            style: labelStyle?.copyWith(
              color: selected ? Colors.white : context.colors.ink,
              fontWeight: FontWeight.w600,
              height: 1.1,
              fontSize: (labelStyle.fontSize ?? 14) * 0.9,
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.onVideoTap,
  });

  final RecordingSession session;
  final ValueChanged<SessionVideo> onVideoTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = session.videos.length;
    final countLabel = count == 0
        ? 'No recordings yet'
        : '$count recording${count == 1 ? '' : 's'}';
    final dateFmt = DateFormat('MMM d, y');
    String? rangeLabel;
    final start = session.startsAt;
    final end = session.endsAt;
    if (start != null && end != null) {
      rangeLabel = start.year == end.year &&
              start.month == end.month &&
              start.day == end.day
          ? dateFmt.format(start)
          : '${dateFmt.format(start)} – ${dateFmt.format(end)}';
    } else if (start != null) {
      rangeLabel = 'Starts ${dateFmt.format(start)}';
    } else if (end != null) {
      rangeLabel = 'Ends ${dateFmt.format(end)}';
    }
    final subtitle = [
      if (rangeLabel != null) rangeLabel,
      countLabel,
    ].join(' · ');

    return Material(
      color: context.colors.listPanel,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.colors.mist),
        ),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: theme.copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            backgroundColor: context.colors.listPanel,
            collapsedBackgroundColor: context.colors.listPanel,
            tilePadding: EdgeInsets.symmetric(
              horizontal: AppLayout.space(context, 16),
              vertical: AppLayout.space(context, 4),
            ),
            childrenPadding: EdgeInsets.fromLTRB(
              AppLayout.space(context, 8),
              0,
              AppLayout.space(context, 8),
              AppLayout.space(context, 10),
            ),
            title: Text(
              session.label,
              style: theme.textTheme.titleLarge?.copyWith(
                color: context.colors.ink,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: theme.textTheme.bodyMedium,
            ),
            children: [
              if (session.videos.isEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppLayout.space(context, 8),
                    0,
                    AppLayout.space(context, 8),
                    AppLayout.space(context, 8),
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'This session has no recordings yet.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                )
              else
                ...session.videos.map(
                  (video) => _SessionVideoRow(
                    video: video,
                    onTap: () => onVideoTap(video),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionVideoRow extends StatelessWidget {
  const _SessionVideoRow({
    required this.video,
    required this.onTap,
  });

  final SessionVideo video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final thumb = video.thumbnailUrl;
    final when = video.publishedAt;
    final whenLabel =
        when == null ? null : DateFormat('MMM d, y').format(when);
    final thumbW = AppLayout.space(context, 88);
    final thumbH = AppLayout.space(context, 50);

    return Padding(
      padding: EdgeInsets.only(bottom: AppLayout.space(context, 6)),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppLayout.space(context, 8),
              vertical: AppLayout.space(context, 6),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: thumbW,
                    height: thumbH,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (thumb != null)
                          Image.network(
                            thumb,
                            fit: BoxFit.cover,
                            errorBuilder: (_, error, stackTrace) =>
                                ColoredBox(color: context.colors.mist),
                          )
                        else
                          ColoredBox(color: context.colors.mist),
                        Align(
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.play_circle_fill,
                            color: Colors.white.withValues(alpha: 0.92),
                            size: AppLayout.fontSize(context, 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: AppLayout.space(context, 12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title.isEmpty ? 'Meditation' : video.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: context.colors.ink,
                          // Absolute sizes override theme fontSizeFactor —
                          // scale via AppLayout so iPad gets 1.5x, iPhone stays 13.5.
                          fontSize: AppLayout.fontSize(context, 13.5),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (whenLabel != null) ...[
                        SizedBox(height: AppLayout.space(context, 2)),
                        Text(
                          whenLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.colors.mutedInk,
                          ),
                        ),
                      ],
                    ],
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
