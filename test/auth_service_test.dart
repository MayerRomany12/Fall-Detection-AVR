import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fall_detection_project/core/constants/app_strings.dart';
import 'package:fall_detection_project/core/routes/app_routes.dart';
import 'package:fall_detection_project/core/theme/app_theme.dart';
import 'package:fall_detection_project/features/auth/login/login_screen.dart';
import 'package:fall_detection_project/features/auth/signup/signup_screen.dart';
import 'package:fall_detection_project/features/home/home_screen.dart';
import 'package:fall_detection_project/services/auth_service.dart';
import 'package:fall_detection_project/services/firebase_bootstrap.dart';

void main() {
  group('FirebaseBootstrap & AuthService error mapping', () {
    test('FirebaseBootstrap stays safely uninitialized in offline tests', () {
      expect(FirebaseBootstrap.isInitialized, isFalse);
      expect(AuthService.instance.isAvailable, isFalse);
      expect(AuthService.instance.isSignedIn, isFalse);
      expect(AuthService.instance.currentUid, isNull);
    });

    test('mapAuthError maps common FirebaseAuthException codes to friendly copy', () {
      final Map<String, String> expectedFragments = <String, String>{
        'invalid-credential': 'Incorrect email address or password',
        'user-not-found': 'No account found',
        'wrong-password': 'Incorrect password',
        'email-already-in-use': 'already exists',
        'weak-password': 'stronger password',
        'invalid-email': 'valid email address',
        'requires-recent-login': 'log in again',
        'too-many-requests': 'Too many attempts',
        'network-request-failed': 'Network error',
      };

      for (final MapEntry<String, String> entry in expectedFragments.entries) {
        final String mapped = AuthService.mapAuthError(
          FirebaseAuthException(code: entry.key, message: 'raw code'),
        );
        expect(mapped, contains(entry.value));
      }

      const AuthServiceException custom = AuthServiceException('Custom auth notice');
      expect(AuthService.mapAuthError(custom), 'Custom auth notice');
    });
  });

  group('LoginScreen & SignUpScreen injected auth handlers', () {
    testWidgets('LoginScreen displays error banner on exception, clears on edit, and navigates on success', (
      WidgetTester tester,
    ) async {
      bool shouldFail = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: <String, WidgetBuilder>{
            AppRoutes.home: (_) => const HomeScreen(),
          },
          home: LoginScreen(
            onLogin: (String email, String password, bool rememberMe) async {
              if (shouldFail) {
                throw const AuthServiceException(
                  'Incorrect email address or password. Please try again.',
                );
              }
              return true;
            },
          ),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.emailAddress),
        'caregiver@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.password),
        'wrongpass',
      );
      await tester.ensureVisible(find.text(AppStrings.login));
      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      expect(
        find.text('Incorrect email address or password. Please try again.'),
        findsOneWidget,
      );
      expect(find.byType(HomeScreen), findsNothing);

      // Editing clears error banner.
      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.password),
        'correctpass',
      );
      await tester.pump();
      expect(
        find.text('Incorrect email address or password. Please try again.'),
        findsNothing,
      );

      shouldFail = false;
      await tester.ensureVisible(find.text(AppStrings.login));
      await tester.tap(find.text(AppStrings.login));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('SignUpScreen displays error banner on exception, clears on edit, and navigates on success', (
      WidgetTester tester,
    ) async {
      bool shouldFail = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: <String, WidgetBuilder>{
            AppRoutes.home: (_) => const HomeScreen(),
          },
          home: SignUpScreen(
            onSignUp: (String fullName, String email, String password) async {
              if (shouldFail) {
                throw const AuthServiceException(
                  'An account with this email address already exists.',
                );
              }
              return true;
            },
          ),
        ),
      );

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
        'secret123',
      );
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.tap(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('An account with this email address already exists.'),
        findsOneWidget,
      );
      expect(find.byType(HomeScreen), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, AppStrings.emailAddress),
        'ahmed.new@example.com',
      );
      await tester.pump();
      expect(
        find.text('An account with this email address already exists.'),
        findsNothing,
      );

      shouldFail = false;
      await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.tap(
        find.widgetWithText(ElevatedButton, AppStrings.createAccount),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });
}
