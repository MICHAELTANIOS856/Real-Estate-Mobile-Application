import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// An owner's name and phone, shared so a tenant can reach them.
class OwnerContact {
  const OwnerContact({required this.name, required this.phone});

  final String name;
  final String phone;
}

/// Owners publish their own name and phone in `owner_contacts/{uid}` so tenants
/// can contact them. The profile in `users` stays private; this document holds
/// only the two fields the owner chooses to share, and only signed-in users can
/// read it one owner at a time.
class OwnerContacts {
  OwnerContacts._();

  static const collectionName = 'owner_contacts';
  static bool _syncedThisRun = false;

  static Future<OwnerContact?> fetch(String ownerId) async {
    if (Firebase.apps.isEmpty) return null;
    if (FirebaseAuth.instance.currentUser == null) return null;
    try {
      final doc = await FirebaseFirestore.instance
          .collection(collectionName)
          .doc(ownerId)
          .get();
      final data = doc.data();
      if (data == null) return null;
      final name = (data['name'] as String?)?.trim() ?? '';
      final phone = (data['phone'] as String?)?.trim() ?? '';
      if (name.isEmpty || phone.isEmpty) return null;
      return OwnerContact(name: name, phone: phone);
    } catch (_) {
      // Missing or unreadable contact: the caller shows a neutral note.
      return null;
    }
  }

  /// Publishes the signed-in owner's name and phone once per app run.
  /// Best effort: a failure only means tenants see the neutral note.
  static Future<void> syncOwnContact({bool force = false}) async {
    if (Firebase.apps.isEmpty) return;
    if (_syncedThisRun && !force) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final name = (profile.data()?['name'] as String?)?.trim() ?? '';
      final phone = (profile.data()?['phone'] as String?)?.trim() ?? '';
      if (name.isEmpty || phone.isEmpty) return;
      final ref = FirebaseFirestore.instance
          .collection(collectionName)
          .doc(user.uid);
      final existing = (await ref.get()).data();
      if (existing != null &&
          existing['name'] == name &&
          existing['phone'] == phone) {
        _syncedThisRun = true;
        return;
      }
      await ref.set({
        'name': name,
        'phone': phone,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _syncedThisRun = true;
    } catch (_) {
      // Rules reject this for consumers; nothing to do.
    }
  }
}
