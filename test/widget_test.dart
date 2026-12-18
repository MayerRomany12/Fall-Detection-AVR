import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fall_detection_project/app.dart';
import 'package:fall_detection_project/core/constants/app_assets.dart';
import 'package:fall_detection_project/core/constants/app_colors.dart';
import 'package:fall_detection_project/core/constants/app_constants.dart';
import 'package:fall_detection_project/core/constants/app_strings.dart';
import 'package:fall_detection_project/core/routes/app_routes.dart';
import 'package:fall_detection_project/core/theme/app_theme.dart';
import 'package:fall_detection_project/data/dummy_data.dart';
import 'package:fall_detection_project/features/alerts/alert_details_screen.dart';
import 'package:fall_detection_project/features/alerts/alerts_screen.dart';
import 'package:fall_detection_project/features/auth/forgot_password/forgot_password_screen.dart';
import 'package:fall_detection_project/features/auth/login/login_screen.dart';
import 'package:fall_detection_project/features/auth/signup/signup_screen.dart';
import 'package:fall_detection_project/features/contacts/add_contact_screen.dart';
import 'package:fall_detection_project/features/contacts/contacts_screen.dart';
import 'package:fall_detection_project/features/contacts/edit_contact_screen.dart';
import 'package:fall_detection_project/features/history/history_screen.dart';
import 'package:fall_detection_project/features/home/home_screen.dart';
import 'package:fall_detection_project/features/settings/change_password_screen.dart';
import 'package:fall_detection_project/features/settings/settings_screen.dart';
import 'package:fall_detection_project/features/splash/splash_screen.dart';
import 'package:fall_detection_project/models/fall_event_model.dart';
import 'package:fall_detection_project/models/sensor_model.dart';
import 'package:fall_detection_project/models/user_model.dart';
import 'package:fall_detection_project/widgets/app_header.dart';

void main() {
  setUp(() {
    DummyData.store.resetForTesting();
  });

  testWidgets(
    'App renders SplashScreen with brand identity and navigates to LoginScreen when unauthenticated',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const FallDetectionApp());

      final MaterialApp app = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(app.title, AppStrings.appFullTitle);
      expect(app.theme?.scaffoldBackgroundColor, AppColors.background);
      expect(app.theme?.colorScheme.primary, AppColors.teal);
      expect(app.theme?.colorScheme.secondary, AppColors.primaryBlue);
      expect(app.theme?.colorScheme.error, AppColors.danger);

      expect(find.text(AppStrings.appNameUppercase), findsOneWidget);
      expect(find.text(AppStrings.appTagline), findsOneWidget);
      expect(find.text(AppStrings.initializingSystem), findsOneWidget);

      await tester.pump(AppConstants.splashDuration);
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(AppStrings.welcomeBack), findsOneWidget);
    },
  );

  testWidgets(
    'SplashScreen navigates to HomeScreen when user is authenticated',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(isAuthenticated: true),
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );

      await tester.pump(AppConstants.splashDuration);
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen and SignUpScreen validate inputs, toggle visibility, and navigate cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.login,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );

      expect(find.text(AppStrings.welcomeBack), findsOneWidget);
      expect(find.text(AppStrings.loginSubtitle), findsOneWidget);
      expect(find.text(AppStrings.emailAddress), findsOneWidget);
      expect(find.text(AppStrings.password), findsOneWidget);
      expect(find.text(AppStrings.rememberMe), findsOneWidget);
      expect(find.text(AppStrings.forgotPassword), findsOneWidget);
      expect(find.text(AppStrings.login), findsOneWidget);

      // Submit empty form -> validation messages shown without overflow.
      await tester.tap(find.text(AppStrings.login));
      await tester.pump();
      expect(find.text('Email Address is required'), findsOneWidget);
      expect(find.text('Password is required'), findsOneWidget);

      // Toggle password visibility icon.
      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      // Toggle Remember Me checkbox.
      await tester.tap(find.text(AppStrings.rememberMe));
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsNothing);
      await tester.tap(find.text(AppStrings.rememberMe));
      await tester.pump();
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      // Navigate to Sign Up screen.
      await tester.ensureVisible(find.text(AppStrings.signUp));
      await tester.tap(find.text(AppStrings.signUp));
      await tester.pumpAndSettle();
      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(find.text(AppStrings.createAccount), findsWidgets);
      expect(find.text(AppStrings.signUpSubtitle), findsOneWidget);

      // Validate password mismatch on Sign Up.
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.fullName),
        'Ahmed Hassan',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.emailAddress),
        'ahmed@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.password),
        'secret123',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.confirmPassword),
        'different',
      );
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.tap(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.pump();
      expect(find.text('Passwords do not match'), findsOneWidget);

      // Navigate back to Login screen.
      await tester.ensureVisible(find.text(AppStrings.login));
      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Login and Sign Up render without overflow on compact screens (360x640)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.login,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text(AppStrings.signUp));
      await tester.tap(find.text(AppStrings.signUp));
      await tester.pumpAndSettle();
      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'LoginScreen navigates to ForgotPasswordScreen, validates email, and returns cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.login,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );

      await tester.ensureVisible(find.text(AppStrings.forgotPassword));
      await tester.tap(find.text(AppStrings.forgotPassword));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(find.text(AppStrings.forgotPassword), findsOneWidget);
      expect(find.text(AppStrings.forgotPasswordDescription), findsOneWidget);
      expect(find.text(AppStrings.enterYourEmail), findsOneWidget);

      final Finder emailField = find.byType(TextField);

      // Empty email triggers validation error.
      await tester.ensureVisible(find.text(AppStrings.sendResetLink));
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pump();
      expect(find.text('Email Address is required'), findsOneWidget);

      // Invalid email triggers format error.
      await tester.enterText(emailField, 'invalid-email');
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);

      // Valid email without connected auth handler shows placeholder notice.
      await tester.enterText(emailField, 'caregiver@example.com');
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pump();
      expect(
        find.text(AppStrings.resetServiceNotConfiguredMessage),
        findsOneWidget,
      );

      // Editing email clears the error banner.
      await tester.enterText(emailField, 'updated@example.com');
      await tester.pump();
      expect(
        find.text(AppStrings.resetServiceNotConfiguredMessage),
        findsNothing,
      );

      // Navigate back to LoginScreen.
      await tester.ensureVisible(find.text(AppStrings.backToLogin));
      await tester.tap(find.text(AppStrings.backToLogin));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ForgotPasswordScreen handles success callback and renders cleanly on compact screens (360x640)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? submittedEmail;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ForgotPasswordScreen(
            onSendResetLink: (String email) async {
              submittedEmail = email;
            },
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.enterYourEmail),
        '  family@example.com  ',
      );
      await tester.ensureVisible(find.text(AppStrings.sendResetLink));
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pumpAndSettle();

      expect(submittedEmail, 'family@example.com');
      expect(find.text(AppStrings.checkYourEmail), findsOneWidget);
      expect(find.text(AppStrings.checkYourEmailMessage), findsOneWidget);
      expect(find.byIcon(Icons.mark_email_read_rounded), findsOneWidget);
      expect(find.text(AppStrings.backToLogin), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ForgotPasswordScreen displays callback error message and allows retry',
    (WidgetTester tester) async {
      bool shouldFail = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ForgotPasswordScreen(
            onSendResetLink: (String email) async {
              if (shouldFail) {
                throw Exception('Reset service temporarily unavailable');
              }
            },
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextField),
        'caregiver@example.com',
      );
      await tester.ensureVisible(find.text(AppStrings.sendResetLink));
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pumpAndSettle();

      expect(
        find.text('Reset service temporarily unavailable'),
        findsOneWidget,
      );
      expect(find.text(AppStrings.checkYourEmail), findsNothing);

      shouldFail = false;
      await tester.tap(find.text(AppStrings.sendResetLink));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.checkYourEmail), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AppHeader renders official logo and page title with theme colors',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            appBar: AppHeader(
              title: AppStrings.systemStatusLabel,
              subtitle: AppStrings.appTagline,
            ),
            body: SizedBox.shrink(),
          ),
        ),
      );

      final Finder logoFinder = find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == AppAssets.appLogo,
      );
      expect(logoFinder, findsOneWidget);
      expect(find.text(AppStrings.systemStatusLabel), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen enforces strict system status rules and renders dashboard cards cleanly on 360x640',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final DateTime now = DateTime(2026, 12, 15, 16, 0);

      // Case 1: Connected + recent + normal -> Normal.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            user: const UserModel(
              id: 'u1',
              fullName: 'Ahmed Hassan',
              email: 'ahmed@example.com',
            ),
            sensor: DummyData.createPreviewSensor(referenceTime: now),
            fallEvents: const <FallEventModel>[],
            contactsCount: 2,
            referenceTime: now,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Hello, Ahmed Hassan!'), findsOneWidget);
      expect(find.text(AppStrings.homeDashboardSubtitle), findsOneWidget);
      expect(find.text(AppStrings.statusNormal), findsWidgets);
      expect(find.text(AppStrings.deviceConnected), findsOneWidget);
      expect(find.text(AppStrings.sensorNameAdxl345), findsOneWidget);
      expect(find.text(AppStrings.accelerationOverTimeTitle), findsOneWidget);
      expect(find.text(AppStrings.noFallEventsRecorded), findsOneWidget);
      expect(find.text('2 Registered Contacts'), findsOneWidget);
      expect(find.text('Last 30s'), findsOneWidget);
      await tester.ensureVisible(find.text('Last 30s'));
      await tester.tap(find.text('Last 30s'));
      await tester.pump();
      expect(find.text('Last 60s'), findsOneWidget);
      expect(find.text('Monitoring Active'), findsNothing);
      expect(find.text('Monitoring Inactive'), findsNothing);

      // Case 2: Outdated data (> 60s) must show No Recent Data instead of Normal.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            user: DummyData.previewUser,
            sensor: SensorModel(
              isConnected: true,
              isFallDetected: false,
              lastDataReceived: now.subtract(const Duration(minutes: 5)),
            ),
            fallEvents: const <FallEventModel>[],
            contactsCount: 1,
            referenceTime: now,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings.statusNoRecentData), findsWidgets);
      expect(find.text(AppStrings.statusNormal), findsNothing);

      // Case 3: Disconnected -> Disconnected + No Recent Data.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HomeScreen(
            user: DummyData.previewUser,
            sensor: const SensorModel(
              isConnected: false,
              isFallDetected: false,
            ),
            fallEvents: const <FallEventModel>[],
            contactsCount: 0,
            referenceTime: now,
          ),
        ),
      );
      expect(find.text(AppStrings.deviceDisconnected), findsOneWidget);
      expect(find.text(AppStrings.statusNoRecentData), findsWidgets);
      expect(find.text(AppStrings.statusNormal), findsNothing);
    },
  );

  testWidgets(
    'Contacts flow supports listing, adding, editing, and deleting contacts without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.contacts,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(ContactsScreen), findsOneWidget);
      expect(find.text(AppStrings.emergencyContactsTitle), findsOneWidget);
      expect(
        find.text(AppStrings.emergencyContactsDescription),
        findsOneWidget,
      );
      expect(find.text('Mona Hassan'), findsOneWidget);

      // Open Add Contact and verify validation.
      await tester.tap(find.text(AppStrings.addContact));
      await tester.pumpAndSettle();
      expect(find.byType(AddContactScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text(AppStrings.saveContact));
      await tester.tap(find.text(AppStrings.saveContact));
      await tester.pump();
      expect(find.text('Contact Name is required'), findsOneWidget);
      expect(find.text('Email Address is required'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(0), 'Sara Ali');
      await tester.enterText(
        find.byType(TextField).at(1),
        'sara.ali@example.com',
      );
      await tester.ensureVisible(find.text(AppStrings.saveContact));
      await tester.tap(find.text(AppStrings.saveContact));
      await tester.pumpAndSettle();

      expect(find.byType(ContactsScreen), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sara Ali'), 100);
      expect(find.text('Sara Ali'), findsOneWidget);
      expect(find.text('sara.ali@example.com'), findsOneWidget);

      // Edit the newly added contact.
      final Finder editIcons = find.byIcon(Icons.edit_outlined);
      await tester.ensureVisible(editIcons.last);
      await tester.pumpAndSettle();
      await tester.tap(editIcons.last);
      await tester.pumpAndSettle();
      expect(find.byType(EditContactScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextField).at(0), 'Sara Updated');
      await tester.ensureVisible(find.text(AppStrings.saveChanges));
      await tester.tap(find.text(AppStrings.saveChanges));
      await tester.pumpAndSettle();

      expect(find.byType(ContactsScreen), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Sara Updated'), 100);
      expect(find.text('Sara Updated'), findsOneWidget);

      // Delete the contact via EditContactScreen confirmation dialog.
      await tester.ensureVisible(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AppStrings.deleteContact));
      await tester.tap(find.text(AppStrings.deleteContact));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.deleteAction));
      await tester.pumpAndSettle();

      expect(find.byType(ContactsScreen), findsOneWidget);
      expect(find.text('Sara Updated'), findsNothing);
    },
  );

  testWidgets(
    'AlertsScreen, AlertDetailsScreen, and HistoryScreen filter and display fall events cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final DateTime now = DateTime(2026, 12, 15, 16, 0);
      final List<FallEventModel> events = <FallEventModel>[
        FallEventModel(
          id: 'f1',
          timestamp: now.subtract(const Duration(hours: 1)),
          status: FallEventStatus.needsAttention,
          deviceInfo: 'Wearable Node • ATmega32',
          sensorData: const FallSensorSnapshot(x: 18.2, y: -9.5, z: 4.1),
        ),
        FallEventModel(
          id: 'f2',
          timestamp: now.subtract(const Duration(days: 3)),
          status: FallEventStatus.reviewed,
          deviceInfo: 'Wearable Node • ATmega32',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AlertsScreen(
            alerts: events,
            onOpenAlertDetails: (FallEventModel e) {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Fall Detected'), findsOneWidget);
      expect(find.text('Needs Attention'), findsOneWidget);

      // Empty Alerts state.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AlertsScreen(alerts: <FallEventModel>[]),
        ),
      );
      expect(find.text(AppStrings.noAlertsYet), findsOneWidget);

      // Alert Details with and without sensor data.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AlertDetailsScreen(event: events.first),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings.alertDetailsTitle), findsOneWidget);
      expect(find.text('18.20'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AlertDetailsScreen(event: events.last),
        ),
      );
      expect(
        find.text(AppStrings.sensorDataUnavailableAtEvent),
        findsOneWidget,
      );

      // History filters: All (2), Today (1), This Week (2), empty check.
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HistoryScreen(events: events, referenceTime: now),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Fall Detected'), findsNWidgets(2));

      await tester.tap(find.text(AppStrings.filterToday));
      await tester.pump();
      expect(find.text('Fall Detected'), findsOneWidget);

      await tester.tap(find.text(AppStrings.filterThisWeek));
      await tester.pump();
      expect(find.text('Fall Detected'), findsNWidgets(2));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: HistoryScreen(
            events: const <FallEventModel>[],
            referenceTime: now,
          ),
        ),
      );
      expect(find.text(AppStrings.noFallEventsRecordedYet), findsOneWidget);
    },
  );

  testWidgets(
    'SettingsScreen and ChangePasswordScreen validate inputs, show unconfigured state, and handle Log Out',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.settings,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text(DummyData.previewUser.fullName), findsOneWidget);
      expect(find.text(DummyData.previewUser.email), findsOneWidget);
      expect(find.text(AppStrings.changePasswordTitle), findsOneWidget);
      expect(find.text(AppStrings.logOut), findsOneWidget);

      // Open Change Password screen.
      await tester.tap(find.text(AppStrings.changePasswordTitle));
      await tester.pumpAndSettle();
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Submit empty -> validation errors.
      await tester.ensureVisible(find.text(AppStrings.saveChanges));
      await tester.tap(find.text(AppStrings.saveChanges));
      await tester.pump();
      expect(find.text('Current Password is required'), findsOneWidget);
      expect(find.text('New Password is required'), findsOneWidget);
      expect(find.text('Confirm New Password is required'), findsOneWidget);

      // Valid submission with no backend handler -> shows not-configured notice (does not fake success).
      await tester.enterText(find.byType(TextField).at(0), 'oldpass1');
      await tester.enterText(find.byType(TextField).at(1), 'newpass123');
      await tester.enterText(find.byType(TextField).at(2), 'newpass123');
      await tester.ensureVisible(find.text(AppStrings.saveChanges));
      await tester.tap(find.text(AppStrings.saveChanges));
      await tester.pump();
      expect(
        find.text(AppStrings.changePasswordNotConfiguredMessage),
        findsOneWidget,
      );

      // Return to Settings and Log Out.
      await tester.ensureVisible(find.byTooltip(AppStrings.backAction));
      await tester.tap(find.byTooltip(AppStrings.backAction));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.ensureVisible(find.text(AppStrings.logOut));
      await tester.tap(find.text(AppStrings.logOut));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.logOutConfirmMessage), findsOneWidget);
      await tester.tap(find.text(AppStrings.logOut).last);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ChangePasswordScreen handles success callback cleanly',
    (WidgetTester tester) async {
      String? capturedCurrent;
      String? capturedNew;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ChangePasswordScreen(
            onChangePassword: (String currentPass, String newPass) async {
              capturedCurrent = currentPass;
              capturedNew = newPass;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField).at(0), 'oldpass1');
      await tester.enterText(find.byType(TextField).at(1), 'newpass123');
      await tester.enterText(find.byType(TextField).at(2), 'newpass123');
      await tester.ensureVisible(find.text(AppStrings.saveChanges));
      await tester.tap(find.text(AppStrings.saveChanges));
      await tester.pumpAndSettle();

      expect(capturedCurrent, 'oldpass1');
      expect(capturedNew, 'newpass123');
      expect(find.text(AppStrings.changePasswordSuccessMessage), findsOneWidget);
    },
  );

  testWidgets(
    'End-to-end navigation connects Login, Home, BottomNav tabs, AlertDetails, and Settings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          initialRoute: AppRoutes.login,
          routes: AppRoutes.routes,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      );

      // Login -> Home.
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.emailAddress),
        'caregiver@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.password),
        'password123',
      );
      await tester.ensureVisible(find.text(AppStrings.login));
      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Home -> Last Fall Card -> AlertDetails -> Back.
      await tester.ensureVisible(find.text(AppStrings.lastFallEventTitle));
      await tester.tap(find.text(AppStrings.lastFallEventTitle));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDetailsScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Bottom navigation: Contacts -> Alerts -> History -> Home.
      await tester.tap(find.text(AppStrings.navContacts));
      await tester.pumpAndSettle();
      expect(find.byType(ContactsScreen), findsOneWidget);

      await tester.tap(find.text(AppStrings.navAlerts));
      await tester.pumpAndSettle();
      expect(find.byType(AlertsScreen), findsOneWidget);

      await tester.tap(find.text(AppStrings.navHistory));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryScreen), findsOneWidget);

      await tester.tap(find.text(AppStrings.navHome));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);

      // Home header Settings icon -> SettingsScreen.
      await tester.tap(find.byTooltip(AppStrings.settingsTooltip));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('caregiver@example.com'), findsOneWidget);
    },
  );
}
