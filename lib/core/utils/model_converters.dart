// Shared safe primitive converters for deserializing JSON/Firestore maps
// into domain models without coupling models directly to cloud_firestore.
abstract final class ModelConverters {
  static double parseDouble(Object? value, {double fallback = 0.0}) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  static int parseInt(Object? value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.round();
    }
    if (value is String) {
      return int.tryParse(value.trim()) ?? fallback;
    }
    return fallback;
  }

  static String parseString(Object? value, {String fallback = ''}) {
    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? fallback : trimmed;
    }
    return fallback;
  }

  static String? parseNullableString(Object? value) {
    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }

  static DateTime? parseTimestamp(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is DateTime) {
      return value;
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is String) {
      return DateTime.tryParse(value.trim());
    }
    // Supports Firestore Timestamp objects (which implement toDate()) via dynamic dispatch.
    try {
      final dynamic result = (value as dynamic).toDate();
      if (result is DateTime) {
        return result;
      }
    } catch (_) {
      // Ignore objects without a callable toDate().
    }
    return null;
  }
}
