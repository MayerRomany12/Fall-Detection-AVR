import '../core/utils/model_converters.dart';

// Fall event lifecycle status shown in alerts, details, and history.
enum FallEventStatus {
  needsAttention,
  reviewed,
}

extension FallEventStatusLabel on FallEventStatus {
  String get label {
    switch (this) {
      case FallEventStatus.needsAttention:
        return 'Needs Attention';
      case FallEventStatus.reviewed:
        return 'Reviewed';
    }
  }

  String get wireValue {
    switch (this) {
      case FallEventStatus.needsAttention:
        return 'needsAttention';
      case FallEventStatus.reviewed:
        return 'reviewed';
    }
  }

  static FallEventStatus fromWireValue(Object? raw) {
    final String normalized =
        ModelConverters.parseString(raw).toLowerCase().replaceAll('_', '');
    if (normalized == 'reviewed') {
      return FallEventStatus.reviewed;
    }
    return FallEventStatus.needsAttention;
  }
}

// Optional ADXL345 acceleration values captured when a fall event occurred.
class FallSensorSnapshot {
  const FallSensorSnapshot({
    required this.x,
    required this.y,
    required this.z,
    this.sensorName = 'ADXL345',
  });

  final double x;
  final double y;
  final double z;
  final String sensorName;

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'sensorName': sensorName,
      'x': x,
      'y': y,
      'z': z,
    };
  }

  factory FallSensorSnapshot.fromMap(Map<String, dynamic> map) {
    return FallSensorSnapshot(
      x: ModelConverters.parseDouble(map['x']),
      y: ModelConverters.parseDouble(map['y']),
      z: ModelConverters.parseDouble(map['z']),
      sensorName: ModelConverters.parseString(
        map['sensorName'],
        fallback: 'ADXL345',
      ),
    );
  }
}

// Historical or active fall detection event model.
class FallEventModel {
  const FallEventModel({
    required this.id,
    this.eventType = 'Fall Detected',
    required this.timestamp,
    this.status = FallEventStatus.needsAttention,
    required this.deviceInfo,
    this.sensorData,
    this.deviceId,
    this.ownerUid,
    this.emailDeliveryStatus,
  });

  final String id;
  final String eventType;
  final DateTime timestamp;
  final FallEventStatus status;
  final String deviceInfo;
  final FallSensorSnapshot? sensorData;
  final String? deviceId;
  final String? ownerUid;
  final String? emailDeliveryStatus;

  FallEventModel copyWith({
    String? id,
    String? eventType,
    DateTime? timestamp,
    FallEventStatus? status,
    String? deviceInfo,
    FallSensorSnapshot? sensorData,
    String? deviceId,
    String? ownerUid,
    String? emailDeliveryStatus,
  }) {
    return FallEventModel(
      id: id ?? this.id,
      eventType: eventType ?? this.eventType,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      deviceInfo: deviceInfo ?? this.deviceInfo,
      sensorData: sensorData ?? this.sensorData,
      deviceId: deviceId ?? this.deviceId,
      ownerUid: ownerUid ?? this.ownerUid,
      emailDeliveryStatus: emailDeliveryStatus ?? this.emailDeliveryStatus,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'eventType': eventType,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'status': status.wireValue,
      'deviceInfo': deviceInfo,
      'sensorData': sensorData?.toMap(),
      if (deviceId != null) 'deviceId': deviceId,
      if (ownerUid != null) 'ownerUid': ownerUid,
      if (emailDeliveryStatus != null)
        'emailDeliveryStatus': emailDeliveryStatus,
    };
  }

  factory FallEventModel.fromMap(
    Map<String, dynamic> map, {
    String? documentId,
  }) {
    FallSensorSnapshot? parsedSensor;
    final Object? rawSensor = map['sensorData'];
    if (rawSensor is Map<String, dynamic>) {
      parsedSensor = FallSensorSnapshot.fromMap(rawSensor);
    } else if (rawSensor is Map) {
      parsedSensor =
          FallSensorSnapshot.fromMap(Map<String, dynamic>.from(rawSensor));
    }

    return FallEventModel(
      id: ModelConverters.parseString(
        map['id'],
        fallback: documentId ?? '',
      ),
      eventType: ModelConverters.parseString(
        map['eventType'],
        fallback: 'Fall Detected',
      ),
      timestamp: ModelConverters.parseTimestamp(map['timestamp']) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      status: FallEventStatusLabel.fromWireValue(map['status']),
      deviceInfo: ModelConverters.parseString(
        map['deviceInfo'],
        fallback: 'Wearable Node • ATmega32 / ADXL345',
      ),
      sensorData: parsedSensor,
      deviceId: ModelConverters.parseNullableString(map['deviceId']),
      ownerUid: ModelConverters.parseNullableString(map['ownerUid']),
      emailDeliveryStatus: ModelConverters.parseNullableString(
        map['emailDeliveryStatus'],
      ),
    );
  }
}
