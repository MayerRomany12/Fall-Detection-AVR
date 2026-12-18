import 'package:material_ui/material_ui.dart';

import '../../data/dummy_data.dart';
import '../../features/alerts/alert_details_screen.dart';
import '../../features/alerts/alerts_screen.dart';
import '../../features/auth/forgot_password/forgot_password_screen.dart';
import '../../features/auth/login/login_screen.dart';
import '../../features/auth/signup/signup_screen.dart';
import '../../features/contacts/add_contact_screen.dart';
import '../../features/contacts/contacts_screen.dart';
import '../../features/contacts/edit_contact_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/settings/change_password_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/splash/splash_screen.dart';
import '../../models/contact_model.dart';
import '../../models/fall_event_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/contacts_service.dart';
import '../../services/fall_events_service.dart';
import '../../widgets/live_screen_connectors.dart';

// Centralized application route names and navigation map.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String contacts = '/contacts';
  static const String addContact = '/contacts/add';
  static const String editContact = '/contacts/edit';
  static const String alerts = '/alerts';
  static const String alertDetails = '/alerts/details';
  static const String history = '/history';
  static const String settings = '/settings';
  static const String changePassword = '/settings/change-password';

  static String? get _activeUid =>
      AuthService.instance.isAvailable ? AuthService.instance.currentUid : null;

  static Widget _buildSplash() {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const SplashScreen();
    }
    return SplashScreen(
      checkAuthenticated: () async {
        if (!auth.isSignedIn) {
          return false;
        }
        final String? uid = auth.currentUid;
        if (uid != null) {
          final UserModel? profile = await auth.fetchUserProfile(uid);
          DummyData.store.completePreviewSignIn(
            fullName: profile?.fullName,
            email: profile?.email,
          );
        }
        return true;
      },
    );
  }

  static Widget _buildLogin() {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const LoginScreen();
    }
    return LoginScreen(
      onLogin: (String email, String password, bool rememberMe) async {
        final UserModel user = await auth.signIn(
          email: email,
          password: password,
        );
        DummyData.store.completePreviewSignIn(
          fullName: user.fullName,
          email: user.email,
        );
        return true;
      },
    );
  }

  static Widget _buildSignUp() {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const SignUpScreen();
    }
    return SignUpScreen(
      onSignUp: (String fullName, String email, String password) async {
        final UserModel user = await auth.signUp(
          fullName: fullName,
          email: email,
          password: password,
        );
        DummyData.store.completePreviewSignIn(
          fullName: user.fullName,
          email: user.email,
        );
        return true;
      },
    );
  }

  static Widget _buildForgotPassword() {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const ForgotPasswordScreen();
    }
    return ForgotPasswordScreen(
      onSendResetLink: auth.sendPasswordResetEmail,
    );
  }

  static Widget _buildHome() {
    final String? uid = _activeUid;
    if (uid != null) {
      return LiveHomeScreenConnector(uid: uid);
    }
    return const HomeScreen();
  }

  static Widget _buildContacts() {
    final String? uid = _activeUid;
    if (uid != null) {
      return LiveContactsScreenConnector(uid: uid);
    }
    return const ContactsScreen();
  }

  static Widget _buildAddContact() {
    final String? uid = _activeUid;
    if (uid != null) {
      return AddContactScreen(
        onSaveContact: (String name, String email) =>
            ContactsService.instance.addContact(
          uid: uid,
          name: name,
          email: email,
        ),
      );
    }
    return const AddContactScreen();
  }

  static Widget _buildEditContact(ContactModel contact) {
    final String? uid = _activeUid;
    if (uid != null) {
      return EditContactScreen(
        contact: contact,
        onUpdateContact: (ContactModel updated) =>
            ContactsService.instance.updateContact(
          uid: uid,
          contact: updated,
        ),
        onDeleteContact: (ContactModel target) =>
            ContactsService.instance.deleteContact(
          uid: uid,
          contactId: target.id,
        ),
      );
    }
    return EditContactScreen(contact: contact);
  }

  static Widget _buildAlerts() {
    final String? uid = _activeUid;
    if (uid != null) {
      return LiveAlertsScreenConnector(uid: uid);
    }
    return const AlertsScreen();
  }

  static Widget _buildAlertDetails(FallEventModel event) {
    final String? uid = _activeUid;
    if (uid != null) {
      return AlertDetailsScreen(
        event: event,
        onMarkReviewed: (FallEventModel target) =>
            FallEventsService.instance.markAsReviewed(target.id),
      );
    }
    return AlertDetailsScreen(event: event);
  }

  static Widget _buildHistory() {
    final String? uid = _activeUid;
    if (uid != null) {
      return LiveHistoryScreenConnector(uid: uid);
    }
    return const HistoryScreen();
  }

  static Future<void> _handleSignOut(BuildContext context) async {
    await AuthService.instance.signOut();
    DummyData.store.logOutPreview();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.login,
        (Route<dynamic> route) => false,
      );
    }
  }

  static Widget _buildSettings(BuildContext context) {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const SettingsScreen();
    }
    final String? uid = auth.currentUid;
    if (uid != null) {
      return LiveSettingsScreenConnector(
        uid: uid,
        onLogOut: () => _handleSignOut(context),
      );
    }
    return SettingsScreen(
      onLogOut: () => _handleSignOut(context),
    );
  }

  static Widget _buildChangePassword() {
    final AuthService auth = AuthService.instance;
    if (!auth.isAvailable) {
      return const ChangePasswordScreen();
    }
    return ChangePasswordScreen(
      onChangePassword: (String currentPassword, String newPassword) =>
          auth.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
    );
  }

  static Map<String, WidgetBuilder> get routes => <String, WidgetBuilder>{
        splash: (BuildContext context) => _buildSplash(),
        login: (BuildContext context) => _buildLogin(),
        signup: (BuildContext context) => _buildSignUp(),
        forgotPassword: (BuildContext context) => _buildForgotPassword(),
        addContact: (BuildContext context) => _buildAddContact(),
        settings: _buildSettings,
        changePassword: (BuildContext context) => _buildChangePassword(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings routeSettings) {
    switch (routeSettings.name) {
      case splash:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildSplash(),
        );
      case login:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildLogin(),
        );
      case signup:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildSignUp(),
        );
      case forgotPassword:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildForgotPassword(),
        );
      case home:
        return _buildTabRoute(
          routeSettings,
          _buildHome(),
        );
      case contacts:
        return _buildTabRoute(
          routeSettings,
          _buildContacts(),
        );
      case addContact:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildAddContact(),
        );
      case editContact:
        final Object? args = routeSettings.arguments;
        if (args is ContactModel) {
          return MaterialPageRoute<void>(
            settings: routeSettings,
            builder: (BuildContext context) => _buildEditContact(args),
          );
        }
        return _buildTabRoute(routeSettings, _buildContacts());
      case alerts:
        return _buildTabRoute(
          routeSettings,
          _buildAlerts(),
        );
      case alertDetails:
        final Object? args = routeSettings.arguments;
        final FallEventModel? event = args is FallEventModel
            ? args
            : (_activeUid == null ? DummyData.store.latestFallEvent : null);
        if (event != null) {
          return MaterialPageRoute<void>(
            settings: routeSettings,
            builder: (BuildContext context) => _buildAlertDetails(event),
          );
        }
        return _buildTabRoute(routeSettings, _buildAlerts());
      case history:
        return _buildTabRoute(
          routeSettings,
          _buildHistory(),
        );
      case settings:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: _buildSettings,
        );
      case changePassword:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildChangePassword(),
        );
      default:
        return MaterialPageRoute<void>(
          settings: routeSettings,
          builder: (BuildContext context) => _buildSplash(),
        );
    }
  }

  static PageRouteBuilder<void> _buildTabRoute(
    RouteSettings settings,
    Widget screen,
  ) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) =>
          screen,
    );
  }
}
