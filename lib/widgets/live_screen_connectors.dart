import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/alerts/alerts_screen.dart';
import '../features/contacts/contacts_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../models/contact_model.dart';
import '../models/fall_event_model.dart';
import '../models/sensor_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/contacts_service.dart';
import '../services/fall_events_service.dart';
import '../services/notification_service.dart';
import '../services/telemetry_service.dart';

// Connects HomeScreen to live Firestore streams (user profile, device telemetry,
// fall events, and emergency contacts) plus a periodic recency tick so stale data
// switches automatically to No Recent Data after 60 seconds.
class LiveHomeScreenConnector extends StatefulWidget {
  const LiveHomeScreenConnector({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  State<LiveHomeScreenConnector> createState() =>
      _LiveHomeScreenConnectorState();
}

class _LiveHomeScreenConnectorState extends State<LiveHomeScreenConnector> {
  Timer? _recencyTimer;
  late Stream<UserModel?> _userStream;
  late Stream<List<FallEventModel>> _eventsStream;
  late Stream<List<ContactModel>> _contactsStream;
  String? _telemetryDeviceId;
  Stream<SensorModel>? _telemetryStream;

  @override
  void initState() {
    super.initState();
    _initUserStreams();
    _recencyTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _initUserStreams() {
    _userStream = AuthService.instance.watchUserProfile(widget.uid);
    _eventsStream = FallEventsService.instance.watchFallEvents(widget.uid);
    _contactsStream = ContactsService.instance.watchContacts(widget.uid);
  }

  Stream<SensorModel> _resolveTelemetryStream(String? deviceId) {
    if (_telemetryStream == null || _telemetryDeviceId != deviceId) {
      _telemetryDeviceId = deviceId;
      _telemetryStream = TelemetryService.instance.watchLatestTelemetry(deviceId);
      if (deviceId != null && deviceId.trim().isNotEmpty) {
        unawaited(NotificationService.instance.subscribeToDevice(deviceId));
      }
    }
    return _telemetryStream!;
  }

  @override
  void didUpdateWidget(covariant LiveHomeScreenConnector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _initUserStreams();
      _telemetryDeviceId = null;
      _telemetryStream = null;
    }
  }

  @override
  void dispose() {
    _recencyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _userStream,
      builder: (BuildContext context, AsyncSnapshot<UserModel?> userSnap) {
        final UserModel? activeUser = userSnap.data;
        final String? deviceId = activeUser?.linkedDeviceId;

        return StreamBuilder<SensorModel>(
          stream: _resolveTelemetryStream(deviceId),
          initialData: const SensorModel(),
          builder: (BuildContext context, AsyncSnapshot<SensorModel> sensorSnap) {
            final SensorModel activeSensor =
                sensorSnap.data ?? const SensorModel();

            return StreamBuilder<List<FallEventModel>>(
              stream: _eventsStream,
              initialData: const <FallEventModel>[],
              builder: (
                BuildContext context,
                AsyncSnapshot<List<FallEventModel>> eventsSnap,
              ) {
                final List<FallEventModel> events =
                    eventsSnap.data ?? const <FallEventModel>[];

                return StreamBuilder<List<ContactModel>>(
                  stream: _contactsStream,
                  initialData: const <ContactModel>[],
                  builder: (
                    BuildContext context,
                    AsyncSnapshot<List<ContactModel>> contactsSnap,
                  ) {
                    final List<ContactModel> contacts =
                        contactsSnap.data ?? const <ContactModel>[];

                    return HomeScreen(
                      user: activeUser,
                      sensor: activeSensor,
                      fallEvents: events,
                      contactsCount: contacts.length,
                      referenceTime: DateTime.now(),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

// Connects ContactsScreen to live Firestore contacts and active fall alert badge count.
class LiveContactsScreenConnector extends StatelessWidget {
  const LiveContactsScreenConnector({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ContactModel>>(
      stream: ContactsService.instance.watchContacts(uid),
      initialData: const <ContactModel>[],
      builder: (
        BuildContext context,
        AsyncSnapshot<List<ContactModel>> contactsSnap,
      ) {
        final List<ContactModel> contacts =
            contactsSnap.data ?? const <ContactModel>[];

        return StreamBuilder<List<FallEventModel>>(
          stream: FallEventsService.instance.watchFallEvents(uid),
          initialData: const <FallEventModel>[],
          builder: (
            BuildContext context,
            AsyncSnapshot<List<FallEventModel>> eventsSnap,
          ) {
            final int alertCount = (eventsSnap.data ?? const <FallEventModel>[])
                .where(
                  (FallEventModel e) =>
                      e.eventType == 'Fall Detected' &&
                      e.status == FallEventStatus.needsAttention,
                )
                .length;

            return ContactsScreen(
              contacts: contacts,
              alertCount: alertCount,
              onDeleteContact: (ContactModel contact) async {
                try {
                  await ContactsService.instance.deleteContact(
                    uid: uid,
                    contactId: contact.id,
                  );
                } catch (error) {
                  if (!context.mounted) {
                    return;
                  }
                  final String msg =
                      error.toString().replaceFirst('Exception: ', '').trim();
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(
                      SnackBar(
                        content: Text(
                          msg.isEmpty ? 'Unable to delete contact.' : msg,
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                }
              },
            );
          },
        );
      },
    );
  }
}

// Connects AlertsScreen to live Firestore Fall Detected events.
class LiveAlertsScreenConnector extends StatelessWidget {
  const LiveAlertsScreenConnector({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FallEventModel>>(
      stream: FallEventsService.instance.watchFallEvents(uid),
      initialData: const <FallEventModel>[],
      builder: (
        BuildContext context,
        AsyncSnapshot<List<FallEventModel>> eventsSnap,
      ) {
        return AlertsScreen(
          alerts: eventsSnap.data ?? const <FallEventModel>[],
        );
      },
    );
  }
}

// Connects HistoryScreen to live Firestore Fall Detected events.
class LiveHistoryScreenConnector extends StatelessWidget {
  const LiveHistoryScreenConnector({
    super.key,
    required this.uid,
  });

  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<FallEventModel>>(
      stream: FallEventsService.instance.watchFallEvents(uid),
      initialData: const <FallEventModel>[],
      builder: (
        BuildContext context,
        AsyncSnapshot<List<FallEventModel>> eventsSnap,
      ) {
        return HistoryScreen(
          events: eventsSnap.data ?? const <FallEventModel>[],
        );
      },
    );
  }
}

// Connects SettingsScreen to live Firestore user profile document and Firebase signOut.
class LiveSettingsScreenConnector extends StatelessWidget {
  const LiveSettingsScreenConnector({
    super.key,
    required this.uid,
    required this.onLogOut,
  });

  final String uid;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: AuthService.instance.watchUserProfile(uid),
      builder: (BuildContext context, AsyncSnapshot<UserModel?> userSnap) {
        return SettingsScreen(
          user: userSnap.data,
          onLogOut: onLogOut,
        );
      },
    );
  }
}
