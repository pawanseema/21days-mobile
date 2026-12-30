import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/meditation_center.dart';
import '../../services/center_location.dart';
import '../../services/centers_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/api_retry.dart';
import '../../utils/layout_breakpoints.dart';

/// In-person centers under Upcoming. Location is requested only when opened.
class NearbyCentersSection extends StatefulWidget {
  const NearbyCentersSection({
    super.key,
    this.service,
    this.locate,
  });

  /// Shown on the heading info icon. Listings are not a live calendar.
  static const listingDisclaimer =
      'Please call the center to confirm the date and time before you go.';

  final CentersService? service;
  final Future<CenterLocationResult> Function()? locate;

  @override
  State<NearbyCentersSection> createState() => _NearbyCentersSectionState();
}

class _NearbyCentersSectionState extends State<NearbyCentersSection> {
  late final CentersService _service = widget.service ?? CentersService();
  late final bool _ownsService = widget.service == null;
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _radiusController = TextEditingController(
    text: '50',
  );

  static const double _milesToKm = 1.60934;
  static const double _defaultRadiusMiles = 50;

  bool _open = false;
  bool _loading = false;
  bool _locationOff = false;
  CenterLocationStatus _locationStatus = CenterLocationStatus.servicesOff;
  String? _error;
  String? _cityQuery;
  List<MeditationCenter> _centers = const [];
  final Map<int, MeditationCenter> _detailCache = {};
  final Map<int, String> _detailErrors = {};
  final Set<int> _expanded = {};
  final Set<int> _detailLoading = {};

  static const _locationOffMessage =
      'Turn on location to find Sahaja Yoga Centers near you.';
  static const _locationDeniedMessage =
      'Allow location to find Sahaja Yoga Centers near you.';
  static const _locationBlockedMessage =
      'Location is blocked. Open Settings, then tap Retry.';
  static const _locationNoFixMessage =
      'Could not get your location. Tap Retry to try again.';

  String get _locationMessage {
    switch (_locationStatus) {
      case CenterLocationStatus.denied:
        return _locationDeniedMessage;
      case CenterLocationStatus.deniedForever:
        return _locationBlockedMessage;
      case CenterLocationStatus.noFix:
        return _locationNoFixMessage;
      case CenterLocationStatus.servicesOff:
      case CenterLocationStatus.ok:
        return _locationOffMessage;
    }
  }

  bool get _showingCity => _cityQuery != null && _cityQuery!.trim().isNotEmpty;

  bool get _nearbyLookupInProgress => _loading && !_showingCity;

  bool get _showCitySearch => !_nearbyLookupInProgress;

  bool get _showUseLocation => !_nearbyLookupInProgress && _showingCity;

  @override
  void dispose() {
    _cityController.dispose();
    _radiusController.dispose();
    if (_ownsService) _service.dispose();
    super.dispose();
  }

  Future<void> _toggleSection() async {
    if (_open) {
      setState(() => _open = false);
      return;
    }
    final startNearby = !_showingCity && _centers.isEmpty && !_loading;
    setState(() {
      _open = true;
      if (startNearby) {
        _loading = true;
        _error = null;
        _locationOff = false;
        _cityQuery = null;
      }
    });
    if (startNearby) {
      await _fetchNearby();
    }
  }

  Future<void> _loadNearby({bool recoverSettings = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _locationOff = false;
      _cityQuery = null;
    });
    await _fetchNearby(recoverSettings: recoverSettings);
  }

  Future<void> _fetchNearby({bool recoverSettings = false}) async {
    try {
      final result = widget.locate != null
          ? await widget.locate!()
          : await currentCenterLocation(recoverSettings: recoverSettings);
      if (!mounted) return;
      if (!result.hasFix) {
        setState(() {
          _loading = false;
          _locationOff = true;
          _locationStatus = result.status;
          _centers = const [];
        });
        return;
      }
      final centers = await _service.fetchNearby(
        lat: result.lat!,
        lng: result.lng!,
      );
      if (!mounted) return;
      setState(() {
        _centers = centers;
        _loading = false;
        _locationOff = false;
      });
    } on ApiHttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.debugDetail;
        _centers = const [];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load nearby Sahaja Yoga Centers.';
        _centers = const [];
      });
    }
  }

  double _radiusMiles() {
    final parsed = double.tryParse(_radiusController.text.trim());
    if (parsed == null || parsed <= 0) return _defaultRadiusMiles;
    return parsed;
  }

  Future<void> _searchCity(String raw) async {
    final query = raw.trim();
    if (query.isEmpty || _loading) return;
    FocusScope.of(context).unfocus();
    final miles = _radiusMiles();
    setState(() {
      _loading = true;
      _error = null;
      _locationOff = false;
      _cityQuery = query;
    });
    try {
      final centers = await _service.fetchSearch(
        query: query,
        radiusKm: miles * _milesToKm,
      );
      if (!mounted) return;
      _cityController.clear();
      setState(() {
        _centers = centers;
        _loading = false;
      });
    } on ApiHttpException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.debugDetail;
        _centers = const [];
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not search for Sahaja Yoga Centers.';
        _centers = const [];
      });
    }
  }

  Future<void> _toggleCenter(MeditationCenter center) async {
    final id = center.id;
    if (_expanded.contains(id)) {
      setState(() => _expanded.remove(id));
      return;
    }
    setState(() {
      _expanded.add(id);
      _detailErrors.remove(id);
    });
    if (_detailCache.containsKey(id) || _detailLoading.contains(id)) return;
    setState(() => _detailLoading.add(id));
    try {
      final detailed = await _service.fetchDetail(id);
      if (!mounted) return;
      _detailCache[id] = MeditationCenter(
        id: detailed.id == 0 ? center.id : detailed.id,
        name: detailed.name.isEmpty ? center.name : detailed.name,
        country: detailed.country.isEmpty ? center.country : detailed.country,
        state: detailed.state.isEmpty ? center.state : detailed.state,
        district: detailed.district.isEmpty ? center.district : detailed.district,
        lat: detailed.lat ?? center.lat,
        lng: detailed.lng ?? center.lng,
        timeDay: detailed.timeDay.isEmpty ? center.timeDay : detailed.timeDay,
        timeHour: detailed.timeHour ?? center.timeHour,
        distanceKm: center.distanceKm,
        detail: detailed.detail,
      );
    } catch (_) {
      if (!mounted) return;
      _detailErrors[id] = 'Could not load the Sahaja Yoga Center details.';
    } finally {
      if (mounted) {
        setState(() => _detailLoading.remove(id));
      }
    }
  }

  Future<void> _openMaps(MeditationCenter center) async {
    final lat = center.lat;
    final lng = center.lng;
    if (lat == null || lng == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.listPanel,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.mist),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: _toggleSection,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Row(
                  children: [
                    const Expanded(child: _UpcomingHeading()),
                    _CornerChevron(expanded: _open),
                  ],
                ),
              ),
            ),
            if (_open) _body(context),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final statusStyle = theme.textTheme.bodyMedium?.copyWith(
      color: context.colors.ink,
      fontWeight: FontWeight.w700,
    );
    final mutedStyle = theme.textTheme.bodyMedium;

    Widget status;
    if (_loading) {
      status = Text(
        _showingCity
            ? 'Finding Sahaja Yoga Centers near $_cityQuery…'
            : 'Finding Sahaja Yoga Centers near you…',
        style: mutedStyle,
      );
    } else if (_locationOff) {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_locationMessage, style: mutedStyle),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _loading ? null : () => _loadNearby(recoverSettings: true),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Retry'),
            ),
          ),
        ],
      );
    } else if (_error != null) {
      status = Text(_error!, style: mutedStyle);
    } else if (_showingCity && _centers.isEmpty) {
      status = Text(
        'No Sahaja Yoga Centers found near $_cityQuery.',
        style: mutedStyle,
      );
    } else if (!_showingCity && _centers.isEmpty) {
      status = Text('No Sahaja Yoga Centers found nearby.', style: mutedStyle);
    } else {
      status = Text(
        _showingCity
            ? 'Sahaja Yoga Centers near $_cityQuery'
            : 'Sahaja Yoga Centers near me',
        style: statusStyle,
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          status,
          if (_centers.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final center in _centers)
              _CenterRow(
                center: center,
                expanded: _expanded.contains(center.id),
                loading: _detailLoading.contains(center.id),
                detail: _detailCache[center.id],
                error: _detailErrors[center.id],
                onToggle: () => _toggleCenter(center),
                onMaps: () => _openMaps(_detailCache[center.id] ?? center),
              ),
          ],
          if (_showCitySearch) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: _cityController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchCity,
                    onEditingComplete: () =>
                        _searchCity(_cityController.text),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: AppLayout.fontSize(context, 16),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Find Sahaja Yoga Centers near a city',
                      prefixIcon: Icon(
                        Icons.search,
                        size: AppLayout.fontSize(context, 22),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    'within',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: context.colors.mutedInk,
                      fontWeight: FontWeight.w700,
                      fontSize: AppLayout.fontSize(context, 14),
                    ),
                  ),
                ),
                SizedBox(
                  width: 92,
                  child: TextField(
                    controller: _radiusController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.search,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onSubmitted: (_) => _searchCity(_cityController.text),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: AppLayout.fontSize(context, 16),
                    ),
                    decoration: const InputDecoration(
                      hintText: '50',
                      suffixText: 'mi',
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (_showUseLocation) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed:
                    _loading ? null : () => _loadNearby(recoverSettings: true),
                child: const Text(
                  'Use my location to see Sahaja Yoga Centers near me',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InPersonInfoTip extends StatelessWidget {
  const _InPersonInfoTip();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: NearbyCentersSection.listingDisclaimer,
      triggerMode: TooltipTriggerMode.tap,
      waitDuration: Duration.zero,
      showDuration: const Duration(seconds: 8),
      preferBelow: true,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(
          Icons.info_outline,
          size: 18,
          semanticLabel: 'About in-person listings',
          color: context.colors.ink.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _UpcomingHeading extends StatelessWidget {
  const _UpcomingHeading();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelSize = (theme.textTheme.labelLarge?.fontSize ?? 14) * 0.75;
    final style = theme.textTheme.labelLarge?.copyWith(
      color: context.colors.ink,
      fontWeight: FontWeight.w700,
      fontSize: labelSize,
      height: 1.2,
    );
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: context.colors.bannerYellow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('Upcoming', style: style),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'In-person meetings at nearby Sahaja Yoga Centers',
            style: style,
          ),
        ),
      ],
    );
  }
}

class _CenterRow extends StatelessWidget {
  const _CenterRow({
    required this.center,
    required this.expanded,
    required this.loading,
    required this.detail,
    required this.error,
    required this.onToggle,
    required this.onMaps,
  });

  final MeditationCenter center;
  final bool expanded;
  final bool loading;
  final MeditationCenter? detail;
  final String? error;
  final VoidCallback onToggle;
  final VoidCallback onMaps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameSize = AppLayout.fontSize(context, 16);
    final metaSize = AppLayout.fontSize(context, 13);
    final metaStyle = theme.textTheme.bodyMedium?.copyWith(
      color: context.colors.mutedInk,
      fontSize: metaSize,
      height: 1.25,
    );
    final lines = [
      if (center.placeLabel.isNotEmpty) center.placeLabel,
      if (center.whenLabel.isNotEmpty) center.whenLabel,
      if (center.distanceKm != null) formatDistanceMiles(center.distanceKm),
    ];
    final shown = detail ?? center;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            center.name.isEmpty ? 'Meditation center' : center.name,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: context.colors.ink,
              fontWeight: FontWeight.w700,
              fontSize: nameSize,
              height: 1.2,
            ),
          ),
          for (final line in lines) Text(line, style: metaStyle),
          if (expanded) ...[
            const SizedBox(height: 4),
            if (loading && detail == null)
              Text('Loading…', style: metaStyle)
            else if (error != null)
              Text(error!, style: metaStyle)
            else ...[
              if (shown.address != null) Text(shown.address!, style: metaStyle),
              if (shown.contactName != null)
                Text(shown.contactName!, style: metaStyle),
              Row(
                children: [
                  if (shown.phone != null)
                    Expanded(child: Text(shown.phone!, style: metaStyle))
                  else
                    const Spacer(),
                  const _InPersonInfoTip(),
                ],
              ),
              if (shown.email != null) Text(shown.email!, style: metaStyle),
              if (shown.lat != null && shown.lng != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: GestureDetector(
                    onTap: onMaps,
                    child: Text(
                      'Open in Maps',
                      style: metaStyle?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: context.colors.ink,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 4),
          GestureDetector(
            onTap: onToggle,
            child: Text(
              expanded ? 'Show Less' : 'Show More',
              style: metaStyle?.copyWith(
                color: context.colors.ink,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerChevron extends StatelessWidget {
  const _CornerChevron({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.ink.withValues(alpha: 0.55);
    return Transform.rotate(
      angle: expanded ? -3 * math.pi / 4 : math.pi / 4,
      child: SizedBox(
        width: 9,
        height: 9,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: color, width: 2.5),
              bottom: BorderSide(color: color, width: 2.5),
            ),
          ),
        ),
      ),
    );
  }
}
