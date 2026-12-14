import 'package:cloud_firestore/cloud_firestore.dart';

class EmergencyContact {
  final String id;
  final String name;
  final String email;
  final String relationship;
  final DateTime? createdAt;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.email,
    this.relationship = 'Trusted Contact',
    this.createdAt,
  });

  factory EmergencyContact.fromMap(Map<String, dynamic> map, String id) {
    final ts = map['createdAt'];
    return EmergencyContact(
      id: id,
      name: (map['name'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      relationship: (map['relationship'] ?? 'Trusted Contact') as String,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'email': email.trim(),
      'relationship': relationship.trim(),
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  EmergencyContact copyWith({
    String? name,
    String? email,
    String? relationship,
  }) {
    return EmergencyContact(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      relationship: relationship ?? this.relationship,
      createdAt: createdAt,
    );
  }
}
