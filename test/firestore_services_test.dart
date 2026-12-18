import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fall_detection_project/core/constants/app_strings.dart';
import 'package:fall_detection_project/core/theme/app_theme.dart';
import 'package:fall_detection_project/data/dummy_data.dart';
import 'package:fall_detection_project/features/alerts/alert_details_screen.dart';
import 'package:fall_detection_project/features/contacts/contacts_screen.dart';
import 'package:fall_detection_project/features/home/home_screen.dart';
import 'package:fall_detection_project/models/contact_model.dart';
import 'package:fall_detection_project/models/fall_event_model.dart';
import 'package:fall_detection_project/models/sensor_model.dart';
import 'package:fall_detection_project/models/user_model.dart';
import 'package:fall_detection_project/services/contacts_service.dart';
import 'package:fall_detection_project/services/fall_events_service.dart';
import 'package:fall_detection_project/services/telemetry_service.dart';

void main() {
  group('Firestore services safe offline fallbacks & domain helpers', () {
    test('services stay safely uninitialized and emit safe fallback streams', () async {
      expect(TelemetryService.instance.isAvailable, isFalse);
      expect(ContactsService.instance.isAvailable, isFalse);
      expect(FallEventsService.instance.isAvailable, isFalse);

      final SensorModel telemetry =
          await TelemetryService.instance.watchLatestTelemetry('device_001').first;
      expect(telemetry.isConnected, isFalse);
      expect(telemetry.lastDataReceived, isNull);
      expect(telemetry.resolveStatus(), SystemMonitoringStatus.noRecentData);

      final List<ContactModel> contacts =
          await ContactsService.instance.watchContacts('uid-1').first;
      expect(contacts, isEmpty);

      final List<FallEventModel> events =
          await FallEventsService.instance.watchFallEvents('uid-1').first;
      expect(events, isEmpty);
    });

    test('filterAndSortFallEvents strips non-fall logs and sorts descending', () {
      final DateTime t1 = DateTime.utc(2026, 12, 16, 10, 0);
      final DateTime t2 = DateTime.utc(2026, 12, 16, 12, 0);
      final List<FallEventModel> raw = <FallEventModel>[
        FallEventModel(
          id: 'conn-1',
          eventType: 'Device Connected',
          timestamp: DateTime.utc(2026, 12, 16, 14, 0),
          deviceInfo: 'ATmega32',
        ),
        FallEventModel(
          id: 'fall-old',
          eventType: 'Fall Detected',
          timestamp: t1,
          deviceInfo: 'ATmega32',
        ),
        FallEventModel(
          id: 'fall-new',
          eventType: 'Fall Detected',
          timestamp: t2,
          deviceInfo: 'ATmega32',
        ),
      ];

      final List<FallEventModel> filtered =
          FallEventsService.filterAndSortFallEvents(raw);
      expect(filtered.length, 2);
      expect(filtered.first.id, 'fall-new');
      expect(filtered.last.id, 'fall-old');
    });

    test('hasDuplicateEmail detects case/whitespace duplicates and excludes editing id', () {
      const List<ContactModel> existing = <ContactModel>[
        ContactModel(id: 'c1', name: 'Mona', email: 'Mona.Hassan@Example.com'),
        ContactModel(id: 'c2', name: 'Omar', email: 'omar@example.com'),
      ];

      expect(
        ContactsService.hasDuplicateEmail(existing, '  mona.hassan@example.com '),
        isTrue,
      );
      expect(
        ContactsService.hasDuplicateEmail(
          existing,
          'mona.hassan@example.com',
          excludeId: 'c1',
        ),
        isFalse,
      );
      expect(
        ContactsService.hasDuplicateEmail(
          existing,
          'omar@example.com',
          excludeId: 'c1',
        ),
        isTrue,
      );
    });
  });

  group('Live screen guards & AlertDetails onMarkReviewed callback', () {
    testWidgets('HomeScreen excludes non-Fall Detected events and flips to No Recent Data after 60s', (
      WidgetTester tester,
    ) async {
      final DateTime now = DateTime(2026, 12, 17, 15, 0);
      final SensorModel freshSensor = SensorModel(
        x: 0.12,
        y: 0.24,
        z: 9.81,
        isConnected: true,
        isFallDetected: false,
        lastDataReceived: now.subtract(const Duration(seconds: 20)),
      );
      final List<FallEventModel> mixedEvents = <FallEventModel>[
        FallEventModel(
          id: 'sys-1',
          eventType: 'Device Disconnected',
          timestamp: now,
          deviceInfo: 'ATmega32',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            user: const UserModel(
              id: 'u1',
              fullName: 'Ahmed',
              email: 'ahmed@example.com',
            ),
            sensor: freshSensor,
            fallEvents: mixedEvents,
            contactsCount: 1,
            referenceTime: now,
          ),
        ),
      );

      expect(find.text(AppStrings.statusNormal), findsOneWidget);
      expect(find.text(AppStrings.noFallEventsRecorded), findsOneWidget);

      // Advance referenceTime past 60s without new telemetry -> must switch to No Recent Data.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            user: const UserModel(
              id: 'u1',
              fullName: 'Ahmed',
              email: 'ahmed@example.com',
            ),
            sensor: freshSensor,
            fallEvents: mixedEvents,
            contactsCount: 1,
            referenceTime: now.add(const Duration(seconds: 75)),
          ),
        ),
      );

      expect(find.text(AppStrings.statusNoRecentData), findsOneWidget);
      expect(find.text(AppStrings.statusNormal), findsNothing);
    });

    testWidgets('AlertDetailsScreen invokes onMarkReviewed, updates UI, and surfaces errors gracefully', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      bool shouldFail = true;
      String? reviewedEventId;

      final FallEventModel fallEvent = FallEventModel(
        id: 'evt-99',
        timestamp: DateTime(2026, 12, 17, 14, 0),
        status: FallEventStatus.needsAttention,
        deviceInfo: 'Wearable Node • ATmega32',
        sensorData: const FallSensorSnapshot(x: 18.4, y: -11.6, z: 4.3),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AlertDetailsScreen(
            event: fallEvent,
            onMarkReviewed: (FallEventModel event) async {
              if (shouldFail) {
                throw Exception('Permission denied');
              }
              reviewedEventId = event.id;
            },
          ),
        ),
      );

      await tester.ensureVisible(find.text(AppStrings.markAsReviewed));
      await tester.tap(find.text(AppStrings.markAsReviewed));
      await tester.pumpAndSettle();

      expect(find.text('Permission denied'), findsOneWidget);
      expect(find.text('Needs Attention'), findsOneWidget);
      expect(reviewedEventId, isNull);

      ScaffoldMessenger.of(
        tester.element(find.byType(AlertDetailsScreen)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      shouldFail = false;
      await tester.ensureVisible(find.text(AppStrings.markAsReviewed));
      await tester.tap(find.text(AppStrings.markAsReviewed));
      await tester.pumpAndSettle();

      expect(reviewedEventId, 'evt-99');
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text(AppStrings.backAction), findsOneWidget);
    });

    testWidgets('ContactsScreen and AppPreviewStore enforce max 3 emergency contacts limit', (
      WidgetTester tester,
    ) async {
      DummyData.store.resetForTesting();
      addTearDown(DummyData.store.resetForTesting);

      // Starts at 2 contacts -> allows adding 3rd contact, then blocks 4th.
      expect(DummyData.store.contacts.length, 2);
      DummyData.store.addContact(name: 'Third Contact', email: 'third@example.com');
      expect(DummyData.store.contacts.length, 3);
      expect(
        () => DummyData.store.addContact(
          name: 'Fourth Contact',
          email: 'fourth@example.com',
        ),
        throwsStateError,
      );

      // UI with 2 contacts keeps Add Contact active and hides limit banner.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ContactsScreen(
            contacts: <ContactModel>[
              ContactModel(id: '1', name: 'One', email: 'one@example.com'),
              ContactModel(id: '2', name: 'Two', email: 'two@example.com'),
            ],
          ),
        ),
      );
      expect(find.text(AppStrings.maxContactsReachedMessage), findsNothing);
      final ElevatedButton enabledBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(enabledBtn.onPressed, isNotNull);

      // UI with 3 contacts disables Add Contact and shows max-limit banner.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ContactsScreen(
            contacts: <ContactModel>[
              ContactModel(id: '1', name: 'One', email: 'one@example.com'),
              ContactModel(id: '2', name: 'Two', email: 'two@example.com'),
              ContactModel(id: '3', name: 'Three', email: 'three@example.com'),
            ],
          ),
        ),
      );
      expect(find.text(AppStrings.maxContactsReachedMessage), findsOneWidget);
      final ElevatedButton disabledBtn = tester.widget<ElevatedButton>(
        find.byType(ElevatedButton),
      );
      expect(disabledBtn.onPressed, isNull);
    });
  });
}
