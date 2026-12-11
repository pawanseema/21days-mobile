import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/meditation_center.dart';
import '../utils/api_retry.dart';
import '../utils/constants.dart';

/// Nearby Sahaja Yoga centers from the media-resources API.
class CentersService {
  CentersService({
    http.Client? client,
    String? baseUrl,
  })  : baseUrl = _normalizeBaseUrl(baseUrl ?? AppConstants.apiBaseUrl),
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final String baseUrl;
  final bool _ownsClient;

  static const double defaultRadiusKm = 50;

  Future<List<MeditationCenter>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = defaultRadiusKm,
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.centersNearbyPath}').replace(
      queryParameters: {
        'lat': lat.toString(),
        'lng': lng.toString(),
        'radiusKm': radiusKm.toString(),
      },
    );
    final decoded = await _getJson(uri, onRetry: onRetry, onSlow: onSlow);
    final results = decoded['results'];
    if (results == null) return const [];
    if (results is! List) {
      throw ApiHttpException(
        'Unexpected nearby centers response shape.',
        retryable: false,
      );
    }
    return results
        .whereType<Map<String, dynamic>>()
        .map(MeditationCenter.fromJson)
        .toList(growable: false);
  }

  Future<List<MeditationCenter>> fetchSearch({
    required String query,
    double radiusKm = defaultRadiusKm,
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.centersSearchPath}').replace(
      queryParameters: {
        'q': query,
        'radiusKm': radiusKm.toString(),
      },
    );
    final decoded = await _getJson(uri, onRetry: onRetry, onSlow: onSlow);
    final results = decoded['results'];
    if (results == null) return const [];
    if (results is! List) {
      throw ApiHttpException(
        'Unexpected center search response shape.',
        retryable: false,
      );
    }
    return results
        .whereType<Map<String, dynamic>>()
        .map(MeditationCenter.fromJson)
        .toList(growable: false);
  }

  Future<MeditationCenter> fetchDetail(
    int id, {
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) async {
    final uri = Uri.parse('$baseUrl${AppConstants.centerDetailPath(id)}');
    final decoded = await _getJson(uri, onRetry: onRetry, onSlow: onSlow);
    return MeditationCenter.fromJson(decoded);
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    ApiOnRetry? onRetry,
    ApiOnSlow? onSlow,
  }) {
    return runWithRetries(
      () => _getJsonOnce(uri),
      onRetry: onRetry,
      onSlow: onSlow,
    );
  }

  Future<Map<String, dynamic>> _getJsonOnce(Uri uri) async {
    late final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 90));
    } on Exception catch (e) {
      throw ApiHttpException(
        'Cannot reach centers API at $uri ($e)',
        retryable: true,
      );
    }

    if (response.statusCode != 200) {
      throw ApiHttpException(
        'Centers API fetch failed (${response.statusCode})',
        retryable: isRetryableStatusCode(response.statusCode),
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw ApiHttpException(
        'Unexpected centers API response shape.',
        retryable: false,
      );
    }
    if (decoded.containsKey('error')) {
      throw ApiHttpException(
        decoded['message']?.toString() ?? decoded['error'].toString(),
        retryable: false,
      );
    }
    return decoded;
  }

  static String _normalizeBaseUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
