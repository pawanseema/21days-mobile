import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_one_days/models/site_notice.dart';

void main() {
  test('parses notice and drops unknown cta', () {
    final notice = SiteNotice.fromJson({
      'id': '2027-s1-start',
      'title': 'New session starting soon',
      'body': 'Session 1 begins January 19.',
      'cta': 'live',
      'cta_label': 'Open Upcoming',
    });
    expect(notice.id, '2027-s1-start');
    expect(notice.cta, 'live');
    expect(notice.ctaLabel, 'Open Upcoming');

    final unknown = SiteNotice.fromJson({
      'id': 'x',
      'title': 'Hi',
      'cta': 'admin',
    });
    expect(unknown.cta, isNull);
  });

  test('prunes dismissed ids that are no longer on the server', () {
    expect(
      pruneDismissedNoticeIds(
        ['2027-s1-start', 'old'],
        ['2027-s2-start'],
      ),
      isEmpty,
    );
    expect(
      pruneDismissedNoticeIds(
        ['2027-s1-start', 'old'],
        ['2027-s1-start'],
      ),
      ['2027-s1-start'],
    );
    expect(
      pruneDismissedNoticeIds(['old'], const <String>[]),
      isEmpty,
    );
  });
}
