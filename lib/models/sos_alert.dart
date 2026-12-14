import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

class SosAlert {
  final String id;
  final SosTriggerType triggerType;
  final DateTime timestamp;
  final double? latitude;
  final double? longitude;
  final String? mapsUrl;
  final List<String> recipients;
  final String status; // 'sent', 'failed', 'test', 'cancelled'
  final bool isTest;
  final String message;

  const SosAlert({
    required this.id,
    required this.triggerType,
    required this.timestamp,
    this.latitude,
    this.longitude,
    this.mapsUrl,
    required this.recipients,
    required this.status,
    this.isTest = false,
    required this.message,
  });

  factory SosAlert.fromMap(Map<String, dynamic> map, String id) {
    final ts = map['timestamp'];
    final triggerName = (map['triggerType'] ?? 'manual') as String;
    final trigger = SosTriggerType.values.firstWhere(
      (e) => e.name == triggerName || e.label == triggerName,
      orElse: () => SosTriggerType.manual,
    );

    return SosAlert(
      id: id,
      triggerType: trigger,
      timestamp: ts is Timestamp ? ts.toDate() : DateTime.now(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      mapsUrl: map['mapsUrl'] as String?,
      recipients: List<String>.from(map['recipients'] ?? const []),
      status: (map['status'] ?? 'sent') as String,
      isTest: (map['isTest'] ?? false) as bool,
      message: (map['message'] ?? '') as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'triggerType': triggerType.name,
      'triggerLabel': triggerType.label,
      'timestamp': Timestamp.fromDate(timestamp),
      'latitude': latitude,
      'longitude': longitude,
      'mapsUrl': mapsUrl,
      'recipients': recipients,
      'status': status,
      'isTest': isTest,
      'message': message,
    };
  }
}
