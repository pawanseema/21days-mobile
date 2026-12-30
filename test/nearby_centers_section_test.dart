import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_one_days/models/meditation_center.dart';
import 'package:twenty_one_days/services/center_location.dart';
import 'package:twenty_one_days/services/centers_service.dart';
import 'package:twenty_one_days/utils/api_retry.dart';
import 'package:twenty_one_days/theme/app_palette.dart';
import 'package:twenty_one_days/views/live/nearby_centers_section.dart';

const _cityHint = 'Find Sahaja Yoga Centers near a city';
const _useLocation = 'Use my location to see Sahaja Yoga Centers near me';
const _locationDenied = 'Allow location to find Sahaja Yoga Centers near you.';
const _retry = 'Retry';

void main() {
  testWidgets('hides city search while nearby lookup is running', (tester) async {
    final gps = Completer<CenterLocationResult>();
    final service = _FakeCentersService(
      nearby: const [
        MeditationCenter(id: 1, name: 'Pleasanton:East Bay'),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        NearbyCentersSection(
          service: service,
          locate: () => gps.future,
        ),
      ),
    );

    await tester.tap(find.text('In-person meetings at nearby Sahaja Yoga Centers'));
    await tester.pump();

    expect(find.text('Finding Sahaja Yoga Centers near you…'), findsOneWidget);
    expect(find.text(_cityHint), findsNothing);
    expect(find.text(_useLocation), findsNothing);

    gps.complete(const CenterLocationResult.ok(37.66, -121.87));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sahaja Yoga Centers near me'), findsOneWidget);
    expect(find.text(_cityHint), findsOneWidget);
    expect(find.text(_useLocation), findsNothing);
  });

  testWidgets('shows city search and a nearby retry when location is denied', (
    tester,
  ) async {
    var locateCalls = 0;
    final secondGps = Completer<CenterLocationResult>();
    final service = _FakeCentersService(
      nearby: const [
        MeditationCenter(id: 1, name: 'Pleasanton:East Bay'),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        NearbyCentersSection(
          service: service,
          locate: () async {
            locateCalls += 1;
            if (locateCalls == 1) {
              return const CenterLocationResult.fail(
                CenterLocationStatus.denied,
              );
            }
            return secondGps.future;
          },
        ),
      ),
    );

    await tester.tap(find.text('In-person meetings at nearby Sahaja Yoga Centers'));
    await tester.pump();
    await tester.pump();

    expect(find.text(_locationDenied), findsOneWidget);
    expect(find.text(_retry), findsOneWidget);
    expect(find.text(_cityHint), findsOneWidget);
    expect(find.text(_useLocation), findsNothing);

    await tester.tap(find.text(_retry));
    await tester.pump();

    expect(find.text('Finding Sahaja Yoga Centers near you…'), findsOneWidget);
    expect(find.text(_cityHint), findsNothing);
    expect(locateCalls, 2);

    secondGps.complete(const CenterLocationResult.ok(37.66, -121.87));
    await tester.pump();
    await tester.pump();

    expect(find.text('Sahaja Yoga Centers near me'), findsOneWidget);
    expect(find.text(_cityHint), findsOneWidget);
    expect(find.text(_useLocation), findsNothing);
  });

  testWidgets('disclaimer appears on a center only after Show More', (tester) async {
    await tester.pumpWidget(
      _wrap(
        NearbyCentersSection(
          service: _FakeCentersService(
            nearby: const [
              MeditationCenter(id: 1, name: 'Pleasanton:East Bay'),
            ],
          ),
          locate: () async => const CenterLocationResult.ok(37.66, -121.87),
        ),
      ),
    );

    await tester.tap(find.text('In-person meetings at nearby Sahaja Yoga Centers'));
    await tester.pump();
    await tester.pump();

    expect(find.byTooltip(NearbyCentersSection.listingDisclaimer), findsNothing);

    await tester.tap(find.text('Show More'));
    await tester.pump();
    await tester.pump();

    expect(find.byTooltip(NearbyCentersSection.listingDisclaimer), findsOneWidget);
  });
}

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      extensions: const <ThemeExtension<dynamic>>[AppPalette.skyYellow],
    ),
    home: Scaffold(body: child),
  );
}

class _FakeCentersService extends CentersService {
  _FakeCentersService({this.nearby = const [], this.search = const []});

  final List<MeditationCenter> nearby;
  final List<MeditationCenter> search;

  @override
  Future<List<MeditationCenter>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = CentersService.defaultRadiusKm,
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    return nearby;
  }

  @override
  Future<List<MeditationCenter>> fetchSearch({
    required String query,
    double radiusKm = CentersService.defaultRadiusKm,
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    return search;
  }

  @override
  Future<MeditationCenter> fetchDetail(
    int id, {
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    return MeditationCenter(
      id: id,
      name: 'Pleasanton:East Bay',
      detail: const {'contact_1_phone': '555-0100'},
    );
  }
}
