import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/fall_event_model.dart';
import 'firebase_bootstrap.dart';

// Streams Fall Detected records for the signed-in user and persists alert review updates.
class FallEventsService {
  FallEventsService({FirebaseFirestore? firestore})
      : _firestoreOverride = firestore;

  static final FallEventsService instance = FallEventsService();

  final FirebaseFirestore? _firestoreOverride;

  bool get isAvailable =>
      _firestoreOverride != null || FirebaseBootstrap.isInitialized;

  FirebaseFirestore get _db =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  static List<FallEventModel> filterAndSortFallEvents(
    Iterable<FallEventModel> rawEvents,
  ) {
    final List<FallEventModel> filtered = rawEvents
        .where((FallEventModel e) => e.eventType == 'Fall Detected')
        .toList(growable: false)
      ..sort(
        (FallEventModel a, FallEventModel b) =>
            b.timestamp.compareTo(a.timestamp),
      );
    return filtered;
  }

  Stream<List<FallEventModel>> watchFallEvents(String ownerUid) {
    final String cleanUid = ownerUid.trim();
    if (!isAvailable || cleanUid.isEmpty) {
      return Stream<List<FallEventModel>>.value(const <FallEventModel>[]);
    }

    return _db
        .collection('fallEvents')
        .where('ownerUid', isEqualTo: cleanUid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final Iterable<FallEventModel> mapped = snapshot.docs.map(
        (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
            FallEventModel.fromMap(doc.data(), documentId: doc.id),
      );
      return filterAndSortFallEvents(mapped);
    });
  }

  Future<void> markAsReviewed(String eventId) async {
    if (!isAvailable) {
      throw StateError('Cloud Firestore is not initialized yet.');
    }
    await _db.collection('fallEvents').doc(eventId.trim()).update(
      <String, dynamic>{
        'status': FallEventStatus.reviewed.wireValue,
        'reviewedAt': FieldValue.serverTimestamp(),
      },
    );
  }
}
