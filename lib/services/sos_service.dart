import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import '../core/constants/app_constants.dart';
import '../models/emergency_contact.dart';
import '../models/sos_alert.dart';
import '../models/user_profile.dart';
import 'location_service.dart';

class SosDispatchResult {
  final SosAlert alert;
  final bool emailSent;
  final String statusMessage;

  const SosDispatchResult({
    required this.alert,
    required this.emailSent,
    required this.statusMessage,
  });
}

class SosService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<SosDispatchResult> sendEmergencyAlert({
    required UserProfile profile,
    required List<EmergencyContact> contacts,
    required SosTriggerType triggerType,
    required LocationResult location,
    required bool isTest,
  }) async {
    final now = DateTime.now();
    final formattedTime = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);
    final recipientEmails = contacts.map((c) => c.email).toList();

    final emergencyMessage = isTest
        ? 'TEST ALERT: This is a simulated SOS test triggered by ${profile.name}. No real emergency has occurred.'
        : 'EMERGENCY! ${profile.name} has triggered a ${triggerType.label} alert and may need immediate assistance.';

    // Test SOS never calls the backend email service
    if (isTest) {
      final testAlert = SosAlert(
        id: '',
        triggerType: triggerType,
        timestamp: now,
        latitude: location.latitude,
        longitude: location.longitude,
        mapsUrl: location.mapsUrl,
        recipients: recipientEmails,
        status: 'test',
        isTest: true,
        message: emergencyMessage,
      );
      return SosDispatchResult(
        alert: testAlert,
        emailSent: false,
        statusMessage:
            'Test SOS completed safely. No emails were sent to your contacts.',
      );
    }

    if (recipientEmails.isEmpty) {
      final failedAlert = SosAlert(
        id: '',
        triggerType: triggerType,
        timestamp: now,
        latitude: location.latitude,
        longitude: location.longitude,
        mapsUrl: location.mapsUrl,
        recipients: const [],
        status: 'failed',
        isTest: false,
        message: 'No emergency contacts configured.',
      );
      return SosDispatchResult(
        alert: failedAlert,
        emailSent: false,
        statusMessage:
            'No emergency contacts found. Please add at least one contact.',
      );
    }

    try {
      final callable = _functions.httpsCallable('sendSosEmail');
      final response = await callable.call<Map<String, dynamic>>({
        'userName': profile.name.isNotEmpty ? profile.name : 'AuraSafe User',
        'userPhone': profile.phone,
        'userEmail': profile.email,
        'alertType': triggerType.label,
        'timestamp': formattedTime,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'mapsUrl': location.mapsUrl,
        'recipients': recipientEmails,
        'subject': AppConstants.sosEmailSubject,
        'message': emergencyMessage,
      });

      final data = response.data;
      final success = data['success'] == true;

      final alert = SosAlert(
        id: '',
        triggerType: triggerType,
        timestamp: now,
        latitude: location.latitude,
        longitude: location.longitude,
        mapsUrl: location.mapsUrl,
        recipients: recipientEmails,
        status: success ? 'sent' : 'failed',
        isTest: false,
        message: emergencyMessage,
      );

      return SosDispatchResult(
        alert: alert,
        emailSent: success,
        statusMessage: success
            ? 'SOS email sent to ${recipientEmails.length} emergency contact(s).'
            : (data['error'] as String? ?? 'Failed to send SOS email.'),
      );
    } catch (e) {
      final failedAlert = SosAlert(
        id: '',
        triggerType: triggerType,
        timestamp: now,
        latitude: location.latitude,
        longitude: location.longitude,
        mapsUrl: location.mapsUrl,
        recipients: recipientEmails,
        status: 'failed',
        isTest: false,
        message: emergencyMessage,
      );
      return SosDispatchResult(
        alert: failedAlert,
        emailSent: false,
        statusMessage: 'Could not reach email backend: $e',
      );
    }
  }
}
