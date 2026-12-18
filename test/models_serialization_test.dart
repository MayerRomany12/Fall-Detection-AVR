import 'package:flutter_test/flutter_test.dart';

import 'package:fall_detection_project/models/contact_model.dart';
import 'package:fall_detection_project/models/fall_event_model.dart';
import 'package:fall_detection_project/models/sensor_model.dart';
import 'package:fall_detection_project/models/user_model.dart';

class _FakeFirestoreTimestamp {
  const _FakeFirestoreTimestamp(this.value);

  final DateTime value;

  DateTime toDate() => value;
}

void main() {
  group('UserModel serialization', () {
    test('roundtrips map with linkedDeviceId and supports clearing it', () {
      const UserModel original = UserModel(
        id: 'uid-101',
        fullName: 'Ahmed Hassan',
        email: 'ahmed@example.com',
        linkedDeviceId: 'device_001',
      );

      final Map<String, dynamic> map = original.toMap();
      final UserModel restored = UserModel.fromMap(map);

      expect(restored.id, 'uid-101');
      expect(restored.fullName, 'Ahmed Hassan');
      expect(restored.email, 'ahmed@example.com');
      expect(restored.linkedDeviceId, 'device_001');

      final UserModel unlinked = restored.copyWith(clearLinkedDeviceId: true);
      expect(unlinked.linkedDeviceId, isNull);
    });

    test('falls back to documentId when map omits id', () {
      final UserModel user = UserModel.fromMap(
        const <String, dynamic>{
          'fullName': 'Mona Ali',
          'email': 'mona@example.com',
        },
        documentId: 'uid-fallback',
      );

      expect(user.id, 'uid-fallback');
      expect(user.linkedDeviceId, isNull);
    });
  });

  group('ContactModel serialization', () {
    test('roundtrips contact data and handles documentId fallback', () {
      const ContactModel contact = ContactModel(
        id: 'c-1',
        name: 'Dr. Kareem',
        email: 'kareem@clinic.org',
      );

      final ContactModel restored = ContactModel.fromMap(contact.toMap());
      expect(restored.id, 'c-1');
      expect(restored.name, 'Dr. Kareem');
      expect(restored.email, 'kareem@clinic.org');

      final ContactModel fromDoc = ContactModel.fromMap(
        const <String, dynamic>{
          'name': 'Sara',
          'email': 'sara@example.com',
        },
        documentId: 'doc-99',
      );
      expect(fromDoc.id, 'doc-99');
    });
  });

  group('SensorModel serialization & status resolution', () {
    test('deserializes mixed numeric types, Timestamp objects, and samples', () {
      final DateTime now = DateTime.utc(2026, 12, 16, 10, 0, 0);
      final Map<String, dynamic> firestorePayload = <String, dynamic>{
        'sensorName': 'ADXL345',
        'deviceInfo': 'Wearable Node • ATmega32 + ADXL345',
        'x': 0,
        'y': -1,
        'z': 9.81,
        'isConnected': true,
        'isFallDetected': false,
        'lastDataReceived':
            _FakeFirestoreTimestamp(now.subtract(const Duration(seconds: 15))),
        'recentSamples': <Map<String, dynamic>>[
          <String, dynamic>{
            'timestamp': _FakeFirestoreTimestamp(
              now.subtract(const Duration(seconds: 45)),
            ),
            'x': 0.1,
            'y': 0.2,
            'z': 9.8,
          },
          <String, dynamic>{
            'secondsAgo': 0,
            'x': 0,
            'y': -1,
            'z': 9.81,
          },
        ],
      };

      final SensorModel sensor = SensorModel.fromMap(
        firestorePayload,
        referenceTime: now,
      );

      expect(sensor.x, 0.0);
      expect(sensor.y, -1.0);
      expect(sensor.z, 9.81);
      expect(sensor.isConnected, isTrue);
      expect(sensor.recentSamples.length, 2);
      expect(sensor.recentSamples.first.secondsAgo, 30);
      expect(
        sensor.resolveStatus(referenceTime: now),
        SystemMonitoringStatus.normal,
      );
      expect(
        sensor.resolveStatus(
          referenceTime: now.add(const Duration(seconds: 65)),
        ),
        SystemMonitoringStatus.noRecentData,
      );
    });

    test('roundtrips toMap and preserves fallDetected state when fresh', () {
      final DateTime now = DateTime.utc(2026, 12, 16, 12, 30, 0);
      final SensorModel original = SensorModel(
        x: 18.4,
        y: -9.1,
        z: 4.2,
        isConnected: true,
        isFallDetected: true,
        lastDataReceived: now.subtract(const Duration(seconds: 5)),
      );

      final SensorModel restored = SensorModel.fromMap(original.toMap());
      expect(
        restored.resolveStatus(referenceTime: now),
        SystemMonitoringStatus.fallDetected,
      );
    });
  });

  group('FallEventModel serialization', () {
    test('roundtrips event with sensorData and backend metadata', () {
      final DateTime eventTime = DateTime.utc(2026, 12, 16, 14, 15, 0);
      final FallEventModel event = FallEventModel(
        id: 'device_001_7_1797430500',
        timestamp: eventTime,
        status: FallEventStatus.needsAttention,
        deviceInfo: 'Wearable Node • ATmega32 / ADXL345',
        deviceId: 'device_001',
        ownerUid: 'uid-101',
        emailDeliveryStatus: 'pending',
        sensorData: const FallSensorSnapshot(x: 18.42, y: -11.65, z: 4.30),
      );

      final FallEventModel restored = FallEventModel.fromMap(event.toMap());
      expect(restored.id, 'device_001_7_1797430500');
      expect(restored.eventType, 'Fall Detected');
      expect(restored.status, FallEventStatus.needsAttention);
      expect(restored.deviceId, 'device_001');
      expect(restored.ownerUid, 'uid-101');
      expect(restored.emailDeliveryStatus, 'pending');
      expect(restored.sensorData, isNotNull);
      expect(restored.sensorData!.x, 18.42);
      expect(restored.timestamp.toUtc(), eventTime);
    });

    test('handles null sensorData and legacy/reviewed status strings', () {
      final FallEventModel restored = FallEventModel.fromMap(
        <String, dynamic>{
          'timestamp': _FakeFirestoreTimestamp(DateTime.utc(2026, 12, 10, 9)),
          'status': 'Reviewed',
          'deviceInfo': 'Wearable Node',
          'sensorData': null,
        },
        documentId: 'fall-reviewed-1',
      );

      expect(restored.id, 'fall-reviewed-1');
      expect(restored.status, FallEventStatus.reviewed);
      expect(restored.sensorData, isNull);
    });
  });
}
