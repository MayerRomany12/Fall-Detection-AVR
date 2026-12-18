import 'dart:math' as math;

import '../core/utils/model_converters.dart';

// Overall wearable safety monitoring status derived from connection, recency, and device state.
enum SystemMonitoringStatus {
  normal,
  fallDetected,
  noRecentData,
}

// A single ADXL345 triaxial acceleration sample within the 30–60 second history window.
class AccelerationSample {
  const AccelerationSample({
    required this.secondsAgo,
    required this.x,
    required this.y,
    required this.z,
  });

  // Seconds elapsed prior to the snapshot time (e.g. 60 down to 0).
  final int secondsAgo;
  final double x;
  final double y;
  final double z;

  // Resultant acceleration magnitude in m/s².
  double get magnitude => math.sqrt(x * x + y * y + z * z);

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'secondsAgo': secondsAgo,
      'x': x,
      'y': y,
      'z': z,
    };
  }

  factory AccelerationSample.fromMap(
    Map<String, dynamic> map, {
    DateTime? referenceTime,
  }) {
    int resolvedSecondsAgo = ModelConverters.parseInt(
      map['secondsAgo'],
      fallback: -1,
    );
    if (resolvedSecondsAgo < 0) {
      final DateTime? sampleTime =
          ModelConverters.parseTimestamp(map['timestamp']);
      if (sampleTime != null) {
        final DateTime anchor = referenceTime ?? DateTime.now();
        resolvedSecondsAgo =
            anchor.difference(sampleTime).inSeconds.clamp(0, 3600);
      } else {
        resolvedSecondsAgo = 0;
      }
    }

    return AccelerationSample(
      secondsAgo: resolvedSecondsAgo,
      x: ModelConverters.parseDouble(map['x']),
      y: ModelConverters.parseDouble(map['y']),
      z: ModelConverters.parseDouble(map['z']),
    );
  }
}

// Snapshot of ADXL345 + ATmega32 gateway telemetry.
class SensorModel {
  const SensorModel({
    this.sensorName = 'ADXL345',
    this.deviceInfo = 'ATmega32 • UART Gateway',
    this.x = 0.0,
    this.y = 0.0,
    this.z = 0.0,
    this.velostat = 0,
    this.piezo = 0,
    this.strapClosed = true,
    this.velostatOk = false,
    this.piezoOk = false,
    this.isConnected = false,
    this.isFallDetected = false,
    this.lastDataReceived,
    this.recentSamples = const <AccelerationSample>[],
  });

  static const Duration defaultRecencyThreshold = Duration(seconds: 60);

  final String sensorName;
  final String deviceInfo;
  final double x;
  final double y;
  final double z;
  final int velostat;
  final int piezo;
  final bool strapClosed;
  final bool velostatOk;
  final bool piezoOk;
  final bool isConnected;
  final bool isFallDetected;
  final DateTime? lastDataReceived;
  final List<AccelerationSample> recentSamples;

  // Connected means the gateway is actively receiving recent UART packets.
  bool hasRecentData({
    DateTime? referenceTime,
    Duration maxAge = defaultRecencyThreshold,
  }) {
    if (!isConnected || lastDataReceived == null) {
      return false;
    }
    final DateTime now = referenceTime ?? DateTime.now();
    final Duration age = now.difference(lastDataReceived!);
    return age >= const Duration(seconds: -30) && age <= maxAge;
  }

  // Normal appears ONLY when connected, data is recent, and device status is normal.
  // Outdated or missing data resolves to No Recent Data instead of Normal.
  SystemMonitoringStatus resolveStatus({
    DateTime? referenceTime,
    Duration maxAge = defaultRecencyThreshold,
  }) {
    if (!hasRecentData(referenceTime: referenceTime, maxAge: maxAge)) {
      return SystemMonitoringStatus.noRecentData;
    }
    if (isFallDetected) {
      return SystemMonitoringStatus.fallDetected;
    }
    return SystemMonitoringStatus.normal;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'sensorName': sensorName,
      'deviceInfo': deviceInfo,
      'x': x,
      'y': y,
      'z': z,
      'velostat': velostat,
      'piezo': piezo,
      'strapClosed': strapClosed,
      'velostatOk': velostatOk,
      'piezoOk': piezoOk,
      'isConnected': isConnected,
      'isFallDetected': isFallDetected,
      'lastDataReceived': lastDataReceived?.toUtc().toIso8601String(),
      'recentSamples':
          recentSamples.map((AccelerationSample s) => s.toMap()).toList(),
    };
  }

  factory SensorModel.fromMap(
    Map<String, dynamic> map, {
    DateTime? referenceTime,
  }) {
    final DateTime? lastReceived =
        ModelConverters.parseTimestamp(map['lastDataReceived']);
    final Object? rawSamples = map['recentSamples'];
    final List<AccelerationSample> parsedSamples = <AccelerationSample>[];

    if (rawSamples is List<dynamic>) {
      final DateTime sampleAnchor =
          lastReceived ?? referenceTime ?? DateTime.now();
      for (final dynamic item in rawSamples) {
        if (item is Map<String, dynamic>) {
          parsedSamples.add(
            AccelerationSample.fromMap(item, referenceTime: sampleAnchor),
          );
        } else if (item is Map) {
          parsedSamples.add(
            AccelerationSample.fromMap(
              Map<String, dynamic>.from(item),
              referenceTime: sampleAnchor,
            ),
          );
        }
      }
    }

    return SensorModel(
      sensorName: ModelConverters.parseString(
        map['sensorName'],
        fallback: 'ADXL345',
      ),
      deviceInfo: ModelConverters.parseString(
        map['deviceInfo'],
        fallback: 'ATmega32 • UART Gateway',
      ),
      x: ModelConverters.parseDouble(map['x']),
      y: ModelConverters.parseDouble(map['y']),
      z: ModelConverters.parseDouble(map['z']),
      velostat: ModelConverters.parseInt(map['velostat']),
      piezo: ModelConverters.parseInt(map['piezo']),
      strapClosed: map['strapClosed'] != false,
      velostatOk: map['velostatOk'] == true,
      piezoOk: map['piezoOk'] == true,
      isConnected: map['isConnected'] == true,
      isFallDetected: map['isFallDetected'] == true,
      lastDataReceived: lastReceived,
      recentSamples: parsedSamples,
    );
  }
}
