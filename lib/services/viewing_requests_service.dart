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

  /// Copies the owner's name and phone onto his requests.
  ///
  /// The owner's own app is the only place those values exist: the tenant's
  /// request is created without them, so an owner's phone never has to be
  /// readable by a consumer. Runs whenever the owner opens his requests.
  static Future<int> stampOwnerContact(String ownerId) async {
    final profile = await _firestore.collection('users').doc(ownerId).get();
    final data = profile.data() ?? const <String, dynamic>{};
    final name = (data['name'] as String?)?.trim() ?? '';
    final phone = (data['phone'] as String?)?.trim() ?? '';
    if (name.isEmpty || phone.isEmpty) return 0;
    final snapshot = await _firestore
        .collection(collectionName)
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final pending = snapshot.docs
        .where((doc) {
          final request = doc.data();
          return request['ownerName'] != name || request['ownerPhone'] != phone;
        })
        .map((doc) => doc.reference)
        .toList();
    for (var start = 0; start < pending.length; start += 10) {
      final batch = _firestore.batch();
      for (final ref in pending.skip(start).take(10)) {
        batch.update(ref, {'ownerName': name, 'ownerPhone': phone});
      }
      await batch.commit();
    }
    return pending.length;
  }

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
