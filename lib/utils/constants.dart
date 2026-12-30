/// Shared app-wide constants for 21Days.
class AppConstants {
  AppConstants._();

  static const String appName = '21Days';
  static const String appTagline = 'Sahaja Yoga Meditation';

  /// Base URL for the 21days-media-resources search API.
  ///
  /// Defaults to local Flask (`http://127.0.0.1:5005`).
  /// Point at Cloud Run with:
  /// Point at Cloud Run with:
  /// `--dart-define=API_BASE_URL=https://na21days-media-api-2g62ryauoq-uc.a.run.app`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:5005',
  );

  /// Semantic video-section search (POST JSON `{ "query", "top_k" }`).
  static const String searchPath = '/search';

  /// Handout / resource search.
  static const String resourceSearchPath = '/api/resources/search';

  /// Related / more-like-this video sections.
  static const String relatedVideosPath = '/api/videos/related';

  /// Today's Meditation recommendation picker.
  static const String dailyMeditationPath =
      '/api/recommendations/daily-meditation';

  /// Feature flags for the HTML UI (more-like-this, debug fields, etc.).
  /// Also carries optional `latestIosVersion` / `latestAndroidVersion`.
  static const String uiConfigPath = '/api/ui-config';

  /// Active in-app banners from `config/notices.json`.
  static const String noticesPath = '/api/notices';

  /// App Store page for Explore 21 Days (track id 6807467774).
  static const String iosStoreUrl = 'https://apps.apple.com/app/id6807467774';

  /// Play Store page for applicationId com.sahajayoga.twenty_one_days.
  static const String androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.sahajayoga.twenty_one_days';

  /// Current / next live meditation session (YouTube + Zoom links).
  static const String liveSessionsPath = '/api/live/sessions';

  /// Latest completed livestream per channel (within ~72h).
  static const String liveRecentPath = '/api/live/recent';

  /// Latest year playlist sliced into configured sessions.
  static const String recordingsPath = '/api/recordings';

  /// Shared Wisdom tab topics (`config/wisdom_topics.json` on the backend).
  static const String wisdomTopicsPath = '/api/wisdom/topics';

  /// SY Centers near a lat/lng (`radiusKm` query param).
  static const String centersNearbyPath = '/api/centers/nearby';

  /// SY Centers matching a city or name (`q` query param).
  static const String centersSearchPath = '/api/centers/search';

  /// One SY Center detail card.
  static String centerDetailPath(int id) => '/api/centers/$id';

  /// Chroma timestamp chapters for one video.
  static String videoChaptersPath(String videoId) =>
      '/api/videos/${Uri.encodeComponent(videoId)}/chapters';
}
