/// One Sahaja Yoga center from `GET /api/centers/nearby` or `/api/centers/{id}`.
class MeditationCenter {
  const MeditationCenter({
    required this.id,
    required this.name,
    this.country = '',
    this.state = '',
    this.district = '',
    this.lat,
    this.lng,
    this.timeDay = '',
    this.timeHour,
    this.distanceKm,
    this.detail = const {},
  });

  final int id;
  final String name;
  final String country;
  final String state;
  final String district;
  final double? lat;
  final double? lng;
  final String timeDay;
  final int? timeHour;
  final double? distanceKm;

  /// Extra fields from `GET /api/centers/{id}` (address, contacts, website).
  final Map<String, dynamic> detail;

  String get placeLabel {
    final parts = [
      if (district.trim().isNotEmpty) district.trim(),
      if (state.trim().isNotEmpty) state.trim(),
    ];
    return parts.join(', ');
  }

  String get whenLabel {
    final day = _titleCaseDay(timeDay);
    final time = formatCenterTimeHour(timeHour);
    if (day.isEmpty) return time;
    if (time.isEmpty) return day;
    return '$day · $time';
  }

  String? get address {
    final value = detail['address']?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  String? get contactName {
    final value = detail['contact_1_name']?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  String? get phone {
    final value = detail['contact_1_phone']?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  String? get email {
    final value = detail['contact_1_email']?.toString().trim() ?? '';
    return value.isEmpty ? null : value;
  }

  factory MeditationCenter.fromJson(Map<String, dynamic> json) {
    final rawDetail = json['detail'];
    return MeditationCenter(
      id: _asInt(json['id']) ?? 0,
      name: (json['name'] ?? '').toString(),
      country: (json['country'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      district: (json['district'] ?? '').toString(),
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      timeDay: (json['timeDay'] ?? json['time_day'] ?? '').toString(),
      timeHour: _asInt(json['timeHour'] ?? json['time_hour']),
      distanceKm: _asDouble(json['distanceKm']),
      detail: rawDetail is Map<String, dynamic>
          ? rawDetail
          : rawDetail is Map
              ? Map<String, dynamic>.from(rawDetail)
              : const {},
    );
  }
}

/// `1930` → `7:30 PM`. Empty when the hour is missing.
/// API distances are km; Upcoming radius and labels use miles.
String formatDistanceMiles(double? distanceKm) {
  if (distanceKm == null) return '';
  const milesToKm = 1.60934;
  return '${(distanceKm / milesToKm).toStringAsFixed(1)} mi';
}

String formatCenterTimeHour(int? timeHour) {
  if (timeHour == null) return '';
  final hour = (timeHour ~/ 100).clamp(0, 23);
  final minute = (timeHour % 100).clamp(0, 59);
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final hour12 = hour % 12 == 0 ? 12 : hour % 12;
  final mm = minute.toString().padLeft(2, '0');
  return '$hour12:$mm $suffix';
}

String _titleCaseDay(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return '';
  final lower = text.toLowerCase();
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

int? _asInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

double? _asDouble(Object? value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
