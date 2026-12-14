import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/emergency_contact.dart';
import '../models/sos_alert.dart';
import '../models/user_profile.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _contactsCol(String uid) =>
      _userDoc(uid).collection('contacts');

  CollectionReference<Map<String, dynamic>> _alertsCol(String uid) =>
      _userDoc(uid).collection('alerts');

  // User Profile
  Future<UserProfile?> getUserProfile(String uid) async {
    final snap = await _userDoc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return UserProfile.fromMap(snap.data()!, uid);
  }

  Future<void> saveUserProfile(UserProfile profile) async {
    await _userDoc(profile.uid).set(profile.toMap(), SetOptions(merge: true));
  }

  // Emergency Contacts
  Stream<List<EmergencyContact>> watchContacts(String uid) {
    return _contactsCol(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => EmergencyContact.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addContact(String uid, EmergencyContact contact) async {
    await _contactsCol(uid).add(contact.toMap());
  }

  Future<void> updateContact(String uid, EmergencyContact contact) async {
    await _contactsCol(uid).doc(contact.id).update({
      'name': contact.name.trim(),
      'email': contact.email.trim(),
      'relationship': contact.relationship.trim(),
    });
  }

  Future<void> deleteContact(String uid, String contactId) async {
    await _contactsCol(uid).doc(contactId).delete();
  }

  // SOS Alert History
  Stream<List<SosAlert>> watchAlerts(String uid) {
    return _alertsCol(uid)
        .orderBy('timestamp', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => SosAlert.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> logAlert(String uid, SosAlert alert) async {
    await _alertsCol(uid).add(alert.toMap());
  }
}
