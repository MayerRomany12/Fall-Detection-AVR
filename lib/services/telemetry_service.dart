import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/sensor_model.dart';
import 'firebase_bootstrap.dart';

// Streams real-time ADXL345 + ATmega32A telemetry written by the Python Gateway
// to `devices/{deviceId}/telemetry/latest`.
class TelemetryService {
  TelemetryService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  static final TelemetryService instance = TelemetryService();

  final FirebaseFirestore? _firestoreOverride;

  bool get isAvailable =>
      _firestoreOverride != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _db =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  Stream<SensorModel> watchLatestTelemetry(String? deviceId) {
    final String cleanDeviceId = deviceId?.trim() ?? '';
    if (!isAvailable || cleanDeviceId.isEmpty) {
      return Stream<SensorModel>.value(const SensorModel());
    }

    return _db
        .collection('devices')
        .doc(cleanDeviceId)
        .collection('telemetry')
        .doc('latest')
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return const SensorModel();
      }
      return SensorModel.fromMap(data);
    });
  }
}
