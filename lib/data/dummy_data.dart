import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/app_strings.dart';
import '../models/contact_model.dart';
import '../models/fall_event_model.dart';
import '../models/sensor_model.dart';
import '../models/user_model.dart';

// Organized temporary preview data for frontend development prior to Firebase
// Auth, Firestore, and Python UART Gateway integration.
// Keep mock fixtures strictly isolated here; screens accept injected domain models
// and fall back to this preview store only when backend streams are absent.
abstract final class DummyData {
  static final AppPreviewStore store = AppPreviewStore();

  static const UserModel previewUser = UserModel(
    id: 'preview-user-1',
    fullName: 'Ahmed Hassan',
    email: 'ahmed.hassan@example.com',
  );

  static SensorModel createPreviewSensor({DateTime? referenceTime}) {
    final DateTime now = referenceTime ?? DateTime.now();
    return SensorModel(
      sensorName: 'ADXL345',
      deviceInfo: 'Wearable Node • ATmega32 + ADXL345 (UART Gateway)',
      x: 0.14,
      y: 0.22,
      z: 9.79,
      isConnected: true,
      isFallDetected: false,
      lastDataReceived: now.subtract(const Duration(seconds: 12)),
      recentSamples: const <AccelerationSample>[
        AccelerationSample(secondsAgo: 60, x: 0.12, y: 0.18, z: 9.80),
        AccelerationSample(secondsAgo: 55, x: 0.18, y: 0.25, z: 9.84),
        AccelerationSample(secondsAgo: 50, x: 0.10, y: 0.19, z: 9.77),
        AccelerationSample(secondsAgo: 45, x: 0.24, y: 0.31, z: 9.89),
        AccelerationSample(secondsAgo: 40, x: 0.15, y: 0.21, z: 9.81),
        AccelerationSample(secondsAgo: 35, x: 0.09, y: 0.17, z: 9.75),
        AccelerationSample(secondsAgo: 30, x: 0.28, y: 0.35, z: 9.94),
        AccelerationSample(secondsAgo: 25, x: 0.20, y: 0.24, z: 9.83),
        AccelerationSample(secondsAgo: 20, x: 0.11, y: 0.16, z: 9.78),
        AccelerationSample(secondsAgo: 15, x: 0.17, y: 0.26, z: 9.82),
        AccelerationSample(secondsAgo: 10, x: 0.13, y: 0.20, z: 9.80),
        AccelerationSample(secondsAgo: 5, x: 0.16, y: 0.23, z: 9.81),
        AccelerationSample(secondsAgo: 0, x: 0.14, y: 0.22, z: 9.79),
      ],
    );
  }

  static List<ContactModel> createPreviewContacts() {
    return const <ContactModel>[
      ContactModel(
        id: 'contact-1',
        name: 'Mona Hassan',
        email: 'mona.hassan@example.com',
      ),
      ContactModel(
        id: 'contact-2',
        name: 'Dr. Kareem Adel',
        email: 'k.adel@healthcare-clinic.example',
      ),
    ];
  }

  static List<FallEventModel> createPreviewFallEvents({DateTime? referenceTime}) {
    final DateTime now = referenceTime ?? DateTime.now();
    return <FallEventModel>[
      FallEventModel(
        id: 'fall-1',
        eventType: 'Fall Detected',
        timestamp: now.subtract(const Duration(hours: 2, minutes: 15)),
        status: FallEventStatus.needsAttention,
        deviceInfo: 'Wearable Node • ATmega32 / ADXL345',
        sensorData: const FallSensorSnapshot(
          x: 18.42,
          y: -11.65,
          z: 4.30,
        ),
      ),
      FallEventModel(
        id: 'fall-2',
        eventType: 'Fall Detected',
        timestamp: now.subtract(const Duration(days: 2, hours: 5)),
        status: FallEventStatus.needsAttention,
        deviceInfo: 'Wearable Node • ATmega32 / ADXL345',
        sensorData: const FallSensorSnapshot(
          x: -14.80,
          y: 13.15,
          z: 3.12,
        ),
      ),
      FallEventModel(
        id: 'fall-3',
        eventType: 'Fall Detected',
        timestamp: now.subtract(const Duration(days: 11, hours: 3)),
        status: FallEventStatus.reviewed,
        deviceInfo: 'Wearable Node • ATmega32 / ADXL345',
        sensorData: const FallSensorSnapshot(
          x: 15.90,
          y: 8.75,
          z: 2.40,
        ),
      ),
    ];
  }
}

// Lightweight in-memory preview state so frontend CRUD and navigation stay
// synchronized across screens until Firebase backend integration is wired.
class AppPreviewStore extends ChangeNotifier {
  AppPreviewStore({DateTime? referenceTime})
      : _user = DummyData.previewUser,
        _sensor = DummyData.createPreviewSensor(referenceTime: referenceTime),
        _contacts = List<ContactModel>.of(DummyData.createPreviewContacts()),
        _fallEvents = List<FallEventModel>.of(
          DummyData.createPreviewFallEvents(referenceTime: referenceTime),
        );

  bool _isAuthenticated = false;
  UserModel _user;
  SensorModel _sensor;
  List<ContactModel> _contacts;
  List<FallEventModel> _fallEvents;
  int _nextContactCounter = 3;

  bool get isAuthenticated => _isAuthenticated;
  UserModel get user => _user;
  SensorModel get sensor => _sensor;
  List<ContactModel> get contacts => List<ContactModel>.unmodifiable(_contacts);

  // Chronological descending list containing exclusively Fall Detected events.
  List<FallEventModel> get fallEvents {
    final List<FallEventModel> sorted = List<FallEventModel>.of(_fallEvents)
      ..sort((FallEventModel a, FallEventModel b) => b.timestamp.compareTo(a.timestamp));
    return List<FallEventModel>.unmodifiable(sorted);
  }

  List<FallEventModel> get attentionAlerts {
    return fallEvents
        .where((FallEventModel e) => e.status == FallEventStatus.needsAttention)
        .toList(growable: false);
  }

  FallEventModel? get latestFallEvent {
    final List<FallEventModel> events = fallEvents;
    return events.isEmpty ? null : events.first;
  }

  void completePreviewSignIn({String? fullName, String? email}) {
    _isAuthenticated = true;
    final String? cleanName = fullName?.trim();
    final String? cleanEmail = email?.trim();
    _user = _user.copyWith(
      fullName: (cleanName != null && cleanName.isNotEmpty) ? cleanName : null,
      email: (cleanEmail != null && cleanEmail.isNotEmpty) ? cleanEmail : null,
    );
    notifyListeners();
  }

  void logOutPreview() {
    _isAuthenticated = false;
    notifyListeners();
  }

  ContactModel addContact({
    required String name,
    required String email,
  }) {
    if (_contacts.length >= AppConstants.maxEmergencyContacts) {
      throw StateError(AppStrings.maxContactsReachedMessage);
    }
    final ContactModel contact = ContactModel(
      id: 'contact-${_nextContactCounter++}',
      name: name.trim(),
      email: email.trim(),
    );
    _contacts = <ContactModel>[..._contacts, contact];
    notifyListeners();
    return contact;
  }

  void updateContact({
    required String id,
    required String name,
    required String email,
  }) {
    _contacts = _contacts
        .map(
          (ContactModel contact) => contact.id == id
              ? contact.copyWith(name: name.trim(), email: email.trim())
              : contact,
        )
        .toList(growable: false);
    notifyListeners();
  }

  void deleteContact(String id) {
    _contacts = _contacts
        .where((ContactModel contact) => contact.id != id)
        .toList(growable: false);
    notifyListeners();
  }

  void markFallEventReviewed(String id) {
    _fallEvents = _fallEvents
        .map(
          (FallEventModel event) => event.id == id
              ? event.copyWith(status: FallEventStatus.reviewed)
              : event,
        )
        .toList(growable: false);
    notifyListeners();
  }

  void resetForTesting({
    UserModel? user,
    SensorModel? sensor,
    List<ContactModel>? contacts,
    List<FallEventModel>? fallEvents,
    bool isAuthenticated = false,
  }) {
    _isAuthenticated = isAuthenticated;
    _user = user ?? DummyData.previewUser;
    _sensor = sensor ?? DummyData.createPreviewSensor();
    _contacts = List<ContactModel>.of(
      contacts ?? DummyData.createPreviewContacts(),
    );
    _fallEvents = List<FallEventModel>.of(
      fallEvents ?? DummyData.createPreviewFallEvents(),
    );
    notifyListeners();
  }
}
