import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/viewing_request.dart';

/// Reads and updates the viewing requests of one owner.
class ViewingRequestsService {
  ViewingRequestsService._();

  static const collectionName = 'viewing_requests';
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Every request on this owner's listings, newest first.
  ///
  /// The query filters by owner only, so no composite index is needed; the
  /// order is applied here.
  static Stream<List<ViewingRequest>> watchOwnerRequests(String ownerId) {
    return _firestore
        .collection(collectionName)
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snapshot) {
          final requests = snapshot.docs
              .map(ViewingRequest.fromFirestore)
              .toList();
          requests.sort(
            (a, b) => (b.createdAt ?? DateTime(1970)).compareTo(
              a.createdAt ?? DateTime(1970),
            ),
          );
          return requests;
        });
  }

  /// How many requests the owner has not opened yet, for the badge.
  static Stream<int> watchUnseenCount(String ownerId) =>
      watchOwnerRequests(ownerId).map((requests) {
        return requests.where((request) => request.isNew).length;
      });

  /// Marks requests as seen. The rules only let the owner set `seenAt`.
  static Future<void> markSeen(Iterable<String> ids) async {
    final pending = ids.toList();
    if (pending.isEmpty) return;
    final batch = _firestore.batch();
    for (final id in pending) {
      batch.update(_firestore.collection(collectionName).doc(id), {
        'seenAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
