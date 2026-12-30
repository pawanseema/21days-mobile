import 'package:flutter_test/flutter_test.dart';
import 'package:twenty_one_days/models/year_recordings.dart';

SessionVideo _video(String id, DateTime? publishedAt) {
  return SessionVideo(
    videoId: id,
    title: id,
    youtubeWatchUrl: 'https://www.youtube.com/watch?v=$id',
    publishedAt: publishedAt,
  );
}

void main() {
  test('orders session videos newest first', () {
    final older = DateTime(2026, 1, 2);
    final newer = DateTime(2026, 3, 4);
    final ordered = videosNewestFirst([
      _video('old', older),
      _video('undated', null),
      _video('new', newer),
    ]);

    expect(ordered.map((video) => video.videoId), ['new', 'old', 'undated']);
  });

  test('parses years index for recording sub-tabs', () {
    final year = YearRecordings.fromJson({
      'year': 2027,
      'title': '21 Days 2027',
      'playlist_id': '',
      'years': [
        {'year': 2027, 'title': '21 Days 2027'},
        {'year': 2026, 'title': '21 Days 2026'},
      ],
      'sessions': [
        {
          'id': '2027-s1',
          'label': 'Session 1',
          'video_count': 21,
          'starts_at': '2027-01-19',
          'ends_at': '2027-03-30',
          'videos': [],
        },
      ],
    });

    expect(year.year, 2027);
    expect(year.years.map((option) => option.year), [2027, 2026]);
    expect(year.sessions.single.startsAt, DateTime(2027, 1, 19));
    expect(year.sessions.single.endsAt, DateTime(2027, 3, 30));
    expect(year.sessions.single.videos, isEmpty);
  });
}
