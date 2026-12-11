import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_one_days/models/meditation_center.dart';

void main() {
  test('formatCenterTimeHour uses a normal space', () {
    expect(formatCenterTimeHour(1930), '7:30 PM');
    expect(formatCenterTimeHour(1000), '10:00 AM');
    expect(formatCenterTimeHour(0), '12:00 AM');
    expect(formatCenterTimeHour(null), '');
  });

  test('parses a nearby center card', () {
    final center = MeditationCenter.fromJson({
      'id': 3513,
      'name': 'Sunnyvale:South Bay',
      'state': 'California',
      'district': 'Santa_Clara_County',
      'timeDay': 'thursday',
      'timeHour': 1930,
      'distanceKm': 10.9,
    });
    expect(center.placeLabel, 'Santa_Clara_County, California');
    expect(center.whenLabel, 'Thursday · 7:30 PM');
    expect(center.distanceKm, 10.9);
  });
}
