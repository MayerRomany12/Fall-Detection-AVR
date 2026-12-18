import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants/app_constants.dart';
import '../core/constants/app_strings.dart';
import '../models/contact_model.dart';
import 'firebase_bootstrap.dart';

// Typed exception surfacing clean emergency contact validation/Firestore errors.
class ContactsServiceException implements Exception {
  const ContactsServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

// Manages per-user emergency email recipients at `users/{uid}/contacts/{contactId}`.
class ContactsService {
  ContactsService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  static final ContactsService instance = ContactsService();

  final FirebaseFirestore? _firestoreOverride;

  bool get isAvailable =>
      _firestoreOverride != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _db =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _contactsRef(String uid) =>
      _db.collection('users').doc(uid).collection('contacts');

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  static bool hasDuplicateEmail(
    List<ContactModel> existing,
    String candidateEmail, {
    String? excludeId,
  }) {
    final String target = normalizeEmail(candidateEmail);
    if (target.isEmpty) {
      return false;
    }
    return existing.any(
      (ContactModel c) =>
          c.id != excludeId && normalizeEmail(c.email) == target,
    );
  }

  Stream<List<ContactModel>> watchContacts(String uid) {
    final String cleanUid = uid.trim();
    if (!isAvailable || cleanUid.isEmpty) {
      return Stream<List<ContactModel>>.value(const <ContactModel>[]);
    }

    return _contactsRef(cleanUid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<ContactModel> list = snapshot.docs
          .map(
            (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
                ContactModel.fromMap(doc.data(), documentId: doc.id),
          )
          .toList(growable: false)
        ..sort(
          (ContactModel a, ContactModel b) =>
              a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      return list;
    });
  }

  Future<List<ContactModel>> _fetchContactsOnce(String uid) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _contactsRef(uid).get();
    return snapshot.docs
        .map(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              ContactModel.fromMap(doc.data(), documentId: doc.id),
        )
        .toList(growable: false);
  }

  Future<ContactModel> addContact({
    required String uid,
    required String name,
    required String email,
  }) async {
    _ensureAvailable();
    final String cleanUid = uid.trim();
    final String cleanName = name.trim();
    final String cleanEmail = email.trim();

    final List<ContactModel> existing = await _fetchContactsOnce(cleanUid);
    if (existing.length >= AppConstants.maxEmergencyContacts) {
      throw const ContactsServiceException(
        AppStrings.maxContactsReachedMessage,
      );
    }
    if (hasDuplicateEmail(existing, cleanEmail)) {
      throw const ContactsServiceException(
        'This email address is already in your emergency contacts.',
      );
    }

    final DocumentReference<Map<String, dynamic>> docRef =
        _contactsRef(cleanUid).doc();
    final ContactModel contact = ContactModel(
      id: docRef.id,
      name: cleanName,
      email: cleanEmail,
    );
    await docRef.set(contact.toMap());
    return contact;
  }

  Future<void> updateContact({
    required String uid,
    required ContactModel contact,
  }) async {
    _ensureAvailable();
    final String cleanUid = uid.trim();
    final ContactModel cleaned = contact.copyWith(
      name: contact.name.trim(),
      email: contact.email.trim(),
    );

    final List<ContactModel> existing = await _fetchContactsOnce(cleanUid);
    if (hasDuplicateEmail(existing, cleaned.email, excludeId: cleaned.id)) {
      throw const ContactsServiceException(
        'This email address is already in your emergency contacts.',
      );
    }

    await _contactsRef(cleanUid).doc(cleaned.id).set(cleaned.toMap());
  }

  Future<void> deleteContact({
    required String uid,
    required String contactId,
  }) async {
    _ensureAvailable();
    await _contactsRef(uid.trim()).doc(contactId.trim()).delete();
  }

  void _ensureAvailable() {
    if (!isAvailable) {
      throw const ContactsServiceException(
        'Cloud Firestore is not initialized yet.',
      );
    }
  }
}
