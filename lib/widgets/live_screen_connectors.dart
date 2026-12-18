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
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _recencyTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() {
          _now = DateTime.now();
        });
      }
    });
  }

  @override
  void dispose() {
    _recencyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: AuthService.instance.watchUserProfile(widget.uid),
      builder: (BuildContext context, AsyncSnapshot<UserModel?> userSnap) {
        final UserModel? activeUser = userSnap.data;
        final String? deviceId = activeUser?.linkedDeviceId;

        return StreamBuilder<SensorModel>(
          stream: TelemetryService.instance.watchLatestTelemetry(deviceId),
          initialData: const SensorModel(),
          builder: (BuildContext context, AsyncSnapshot<SensorModel> sensorSnap) {
            final SensorModel activeSensor =
                sensorSnap.data ?? const SensorModel();

            return StreamBuilder<List<FallEventModel>>(
              stream: FallEventsService.instance.watchFallEvents(widget.uid),
              initialData: const <FallEventModel>[],
              builder: (
                BuildContext context,
                AsyncSnapshot<List<FallEventModel>> eventsSnap,
              ) {
                final List<FallEventModel> events =
                    eventsSnap.data ?? const <FallEventModel>[];

                return StreamBuilder<List<ContactModel>>(
                  stream: ContactsService.instance.watchContacts(widget.uid),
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
                      referenceTime: _now,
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
