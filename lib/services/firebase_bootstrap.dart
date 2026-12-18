import 'package:firebase_core/firebase_core.dart';

// Handles safe Firebase initialization with graceful fallback when running
// offline widget tests or before platform Firebase config files are attached.
abstract final class FirebaseBootstrap {
  static bool _isInitialized = false;
  static String? _initializationError;

  static bool get isInitialized => _isInitialized;
  static String? get initializationError => _initializationError;

  static Future<bool> initialize({FirebaseOptions? options}) async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _isInitialized = true;
        _initializationError = null;
        return true;
      }

      await Firebase.initializeApp(options: options);
      _isInitialized = true;
      _initializationError = null;
      return true;
    } catch (error) {
      _isInitialized = false;
      _initializationError = error.toString();
      return false;
    }
  }
}
