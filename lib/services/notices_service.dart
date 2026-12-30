import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/site_notice.dart';
import '../utils/constants.dart';

/// Fetches `GET /api/notices` and stores dismissed ids on device.
class NoticesService {
  NoticesService({
    http.Client? client,
    String? baseUrl,
  })  : baseUrl = _normalizeBaseUrl(baseUrl ?? AppConstants.apiBaseUrl),
        _client = client ?? http.Client();

  static const String dismissedIdsKey = 'dismissed_notice_ids';

  final http.Client _client;
  final String baseUrl;

  Future<List<SiteNotice>> fetchActiveNotices() async {
    final uri = Uri.parse('$baseUrl${AppConstants.noticesPath}');
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) return const [];
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return const [];
    final raw = decoded['notices'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(SiteNotice.fromJson)
        .where((notice) => notice.id.isNotEmpty && notice.title.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<String>> loadDismissedIds({SharedPreferences? prefs}) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    return store.getStringList(dismissedIdsKey) ?? const [];
  }

  Future<void> saveDismissedIds(
    List<String> ids, {
    SharedPreferences? prefs,
  }) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    await store.setStringList(dismissedIdsKey, ids);
  }

  Future<List<String>> pruneAndStore(
    Iterable<String> currentIds, {
    SharedPreferences? prefs,
  }) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final pruned = pruneDismissedNoticeIds(
      store.getStringList(dismissedIdsKey) ?? const [],
      currentIds,
    );
    await store.setStringList(dismissedIdsKey, pruned);
    return pruned;
  }

  Future<void> dismiss(String id, {SharedPreferences? prefs}) async {
    final store = prefs ?? await SharedPreferences.getInstance();
    final next = {
      ...?store.getStringList(dismissedIdsKey),
      id,
    }.toList(growable: false);
    await store.setStringList(dismissedIdsKey, next);
  }

  void dispose() => _client.close();

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }
}
