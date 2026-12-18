import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_model.dart';
import 'firebase_bootstrap.dart';

// Typed exception surfacing clean user-facing authentication messages.
class AuthServiceException implements Exception {
  const AuthServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

// Encapsulates Firebase Authentication and user profile persistence in Firestore.
// Lazily accesses Firebase instances only when FirebaseBootstrap.isInitialized is true
// (or when test doubles are injected), keeping widget tests completely isolated.
class AuthService {
  AuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _authOverride = auth,
        _firestoreOverride = firestore;

  static final AuthService instance = AuthService();

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  bool get isAvailable =>
      _authOverride != null || FirebaseBootstrap.isInitialized;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _db =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  bool get isSignedIn {
    if (!isAvailable) {
      return false;
    }
    return _auth.currentUser != null;
  }

  String? get currentUid => isAvailable ? _auth.currentUser?.uid : null;

  Stream<User?> authStateChanges() {
    if (!isAvailable) {
      return Stream<User?>.value(null);
    }
    return _auth.authStateChanges();
  }

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    _ensureAvailable();
    try {
      final UserCredential credential =
          await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthServiceException(
          'Unable to complete sign in. Please try again.',
        );
      }

      final UserModel? existing = await fetchUserProfile(firebaseUser.uid);
      if (existing != null) {
        return existing;
      }

      final String fallbackName = _resolveDisplayName(
        firebaseUser.displayName,
        firebaseUser.email ?? email.trim(),
      );
      final UserModel created = UserModel(
        id: firebaseUser.uid,
        fullName: fallbackName,
        email: (firebaseUser.email ?? email).trim(),
      );
      await _db
          .collection('users')
          .doc(firebaseUser.uid)
          .set(created.toMap());
      return created;
    } catch (error) {
      throw AuthServiceException(mapAuthError(error));
    }
  }

  Future<UserModel> signUp({
    required String fullName,
    required String email,
    required String password,
    String? defaultDeviceId,
  }) async {
    _ensureAvailable();
    final String cleanName = fullName.trim();
    final String cleanEmail = email.trim();
    final String? cleanDeviceId =
        (defaultDeviceId != null && defaultDeviceId.trim().isNotEmpty)
            ? defaultDeviceId.trim()
            : null;

    try {
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: password,
      );
      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthServiceException(
          'Unable to create your account. Please try again.',
        );
      }

      await firebaseUser.updateDisplayName(cleanName);

      final UserModel userModel = UserModel(
        id: firebaseUser.uid,
        fullName: cleanName,
        email: cleanEmail,
        linkedDeviceId: cleanDeviceId,
      );
      await _db
          .collection('users')
          .doc(firebaseUser.uid)
          .set(userModel.toMap());
      return userModel;
    } catch (error) {
      throw AuthServiceException(mapAuthError(error));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    _ensureAvailable();
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } catch (error) {
      throw AuthServiceException(mapAuthError(error));
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _ensureAvailable();
    final User? firebaseUser = _auth.currentUser;
    final String? userEmail = firebaseUser?.email;
    if (firebaseUser == null || userEmail == null || userEmail.trim().isEmpty) {
      throw const AuthServiceException(
        'Please sign in again before changing your password.',
      );
    }

    try {
      final AuthCredential credential = EmailAuthProvider.credential(
        email: userEmail,
        password: currentPassword,
      );
      await firebaseUser.reauthenticateWithCredential(credential);
      await firebaseUser.updatePassword(newPassword);
    } catch (error) {
      throw AuthServiceException(mapAuthError(error));
    }
  }

  Future<void> signOut() async {
    if (!isAvailable) {
      return;
    }
    await _auth.signOut();
  }

  Future<UserModel?> fetchUserProfile(String uid) async {
    if (!isAvailable || uid.trim().isEmpty) {
      return null;
    }
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _db.collection('users').doc(uid).get();
    final Map<String, dynamic>? data = snapshot.data();
    if (!snapshot.exists || data == null) {
      return null;
    }
    return UserModel.fromMap(data, documentId: snapshot.id);
  }

  Stream<UserModel?> watchUserProfile(String uid) {
    if (!isAvailable || uid.trim().isEmpty) {
      return Stream<UserModel?>.value(null);
    }
    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
      final Map<String, dynamic>? data = snapshot.data();
      if (!snapshot.exists || data == null) {
        return null;
      }
      return UserModel.fromMap(data, documentId: snapshot.id);
    });
  }

  void _ensureAvailable() {
    if (!isAvailable) {
      throw const AuthServiceException(
        'Firebase Authentication is not configured yet.',
      );
    }
  }

  static String _resolveDisplayName(String? displayName, String email) {
    final String trimmed = displayName?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final int atIndex = email.indexOf('@');
    if (atIndex > 0) {
      return email.substring(0, atIndex);
    }
    return 'Fall Detection User';
  }

  static String mapAuthError(Object error) {
    if (error is AuthServiceException) {
      return error.message;
    }
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-credential':
        case 'INVALID_LOGIN_CREDENTIALS':
          return 'Incorrect email address or password. Please try again.';
        case 'user-not-found':
          return 'No account found with this email address.';
        case 'wrong-password':
          return 'Incorrect password. Please try again.';
        case 'email-already-in-use':
          return 'An account with this email address already exists.';
        case 'weak-password':
          return 'Please choose a stronger password (at least 6 characters).';
        case 'invalid-email':
          return 'Please enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled. Please contact support.';
        case 'requires-recent-login':
          return 'For your security, please log in again before changing your password.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait a moment and try again.';
        case 'network-request-failed':
          return 'Network error. Please check your internet connection.';
        case 'operation-not-allowed':
          return 'Email/password sign-in is not enabled in Firebase Authentication.';
        default:
          final String msg = (error.message ?? '').trim();
          if (msg.isNotEmpty) {
            return msg;
          }
      }
    }
    final String raw = error.toString().replaceFirst('Exception: ', '').trim();
    if (raw.isNotEmpty) {
      return raw;
    }
    return 'Authentication request failed. Please try again.';
  }
}
