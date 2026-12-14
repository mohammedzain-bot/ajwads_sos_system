import 'dart:async';
import 'dart:io' show Platform;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';

import '../core/constants/app_constants.dart';
import '../models/emergency_contact.dart';
import '../models/safety_settings.dart';
import '../models/sos_alert.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/background_monitoring_service.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/sensor_service.dart';
import '../services/settings_storage_service.dart';
import '../services/sos_service.dart';

class SafetyProvider extends ChangeNotifier with WidgetsBindingObserver {
  final bool isDemoMode;

  AuthService? _authService;
  FirestoreService? _firestoreService;
  final LocationService _locationService = LocationService();
  final SensorService _sensorService = SensorService();
  final BackgroundMonitoringService _backgroundService =
      BackgroundMonitoringService();
  SosService? _sosService;
  final NotificationService _notificationService = NotificationService();
  final SettingsStorageService _settingsStorage = SettingsStorageService();

  User? _firebaseUser;
  bool _demoAuthenticated = false;
  UserProfile? _userProfile;
  List<EmergencyContact> _contacts = [];
  List<SosAlert> _alerts = [];
  SafetySettings _settings = const SafetySettings();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<List<EmergencyContact>>? _contactsSub;
  StreamSubscription<List<SosAlert>>? _alertsSub;

  // Active SOS / Countdown state
  bool _isSosScreenActive = false;
  bool _isSendingSos = false;
  bool _isTestSos = false;
  SosTriggerType _activeTriggerType = SosTriggerType.manual;
  int _remainingSeconds = AppConstants.defaultCountdownSeconds;
  Timer? _countdownTimer;
  LocationResult? _lastLocation;
  String? _lastSosResultMessage;
  bool? _lastSosSucceeded;

  // Navigation callback when sensor triggers SOS
  VoidCallback? onNavigateToSosScreen;

  SafetyProvider({this.isDemoMode = false}) {
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  // Getters
  User? get firebaseUser => _firebaseUser;
  UserProfile? get userProfile => _userProfile;
  List<EmergencyContact> get contacts => _contacts;
  List<SosAlert> get alerts => _alerts;
  SafetySettings get settings => _settings;

  bool get isAuthenticated =>
      isDemoMode ? _demoAuthenticated : _firebaseUser != null;
  bool get isMonitoring =>
      _sensorService.isMonitoring || _settings.monitoringActive;
  bool get isAndroidBackgroundSupported => !kIsWeb && Platform.isAndroid;
  bool get isSosScreenActive => _isSosScreenActive;
  bool get isSendingSos => _isSendingSos;
  bool get isTestSos => _isTestSos;
  SosTriggerType get activeTriggerType => _activeTriggerType;
  int get remainingSeconds => _remainingSeconds;
  LocationResult? get lastLocation => _lastLocation;
  String? get lastSosResultMessage => _lastSosResultMessage;
  bool? get lastSosSucceeded => _lastSosSucceeded;

  Future<void> _init() async {
    _settings = await _settingsStorage.loadSettings();
    if (!kIsWeb) {
      await _notificationService.init();
      await _backgroundService.init();
      FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    }

    if (isDemoMode) {
      _loadDemoData();
      return;
    }

    _authService = AuthService();
    _firestoreService = FirestoreService();
    _sosService = SosService();

    _authSub = _authService!.authStateChanges.listen((user) async {
      _firebaseUser = user;
      if (user != null) {
        await _loadUserData(user);
      } else {
        _clearUserData();
      }
      notifyListeners();
    });
  }

  void _loadDemoData() {
    _demoAuthenticated = true;
    _userProfile = const UserProfile(
      uid: 'demo-user',
      name: 'Ananya Sharma',
      phone: '+91 98765 43210',
      email: 'ananya.sharma@example.com',
    );
    _contacts = [
      const EmergencyContact(
        id: 'demo-1',
        name: 'Priya Sharma',
        email: 'priya.family@example.com',
        relationship: 'Sister',
      ),
      const EmergencyContact(
        id: 'demo-2',
        name: 'Meera Nair',
        email: 'meera.friend@example.com',
        relationship: 'Close Friend',
      ),
    ];
    _alerts = [
      SosAlert(
        id: 'alert-1',
        triggerType: SosTriggerType.manual,
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        latitude: 12.9716,
        longitude: 77.5946,
        mapsUrl: 'https://maps.google.com/?q=12.9716,77.5946',
        recipients: const [
          'priya.family@example.com',
          'meera.friend@example.com',
        ],
        status: 'test',
        isTest: true,
        message: 'Simulated Test SOS run.',
      ),
    ];
    notifyListeners();
  }

  Future<void> _loadUserData(User user) async {
    _userProfile = await _firestoreService!.getUserProfile(user.uid);
    _userProfile ??= UserProfile(
      uid: user.uid,
      name: user.displayName ?? 'AuraSafe User',
      phone: '',
      email: user.email ?? '',
    );

    _contactsSub?.cancel();
    _contactsSub = _firestoreService!.watchContacts(user.uid).listen((list) {
      _contacts = list;
      notifyListeners();
    });

    _alertsSub?.cancel();
    _alertsSub = _firestoreService!.watchAlerts(user.uid).listen((list) {
      _alerts = list;
      notifyListeners();
    });

    if (_settings.monitoringActive &&
        (_settings.dropDetectionEnabled || _settings.shakeDetectionEnabled)) {
      await startSafetyMonitoring(skipPermissionPrompt: true);
    }
  }

  void _clearUserData() {
    _contactsSub?.cancel();
    _alertsSub?.cancel();
    _userProfile = null;
    _contacts = [];
    _alerts = [];
    stopSafetyMonitoring();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // On non-Android platforms, resume foreground sensor stream if needed
    if (!kIsWeb &&
        !Platform.isAndroid &&
        state == AppLifecycleState.resumed &&
        _settings.monitoringActive &&
        !_sensorService.isMonitoring &&
        _firebaseUser != null) {
      _startSensorStreams();
    }
  }

  // Auth methods
  Future<void> signIn(String email, String password) async {
    if (isDemoMode) {
      _demoAuthenticated = true;
      notifyListeners();
      return;
    }
    await _authService!.signIn(email: email, password: password);
  }

  Future<void> register({
    required String name,
    required String phone,
    required String email,
    required String password,
  }) async {
    if (isDemoMode) {
      _demoAuthenticated = true;
      _userProfile = UserProfile(
        uid: 'demo-user',
        name: name.trim(),
        phone: phone.trim(),
        email: email.trim(),
      );
      notifyListeners();
      return;
    }
    final cred = await _authService!.register(
      email: email,
      password: password,
      name: name,
    );
    final uid = cred.user!.uid;
    final profile = UserProfile(
      uid: uid,
      name: name.trim(),
      phone: phone.trim(),
      email: email.trim(),
    );
    await _firestoreService!.saveUserProfile(profile);
    _userProfile = profile;
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    if (isDemoMode) return;
    await _authService!.sendPasswordReset(email);
  }

  Future<void> signOut() async {
    stopSafetyMonitoring();
    if (isDemoMode) {
      _demoAuthenticated = false;
      notifyListeners();
      return;
    }
    await _authService!.signOut();
  }

  // Profile & Contacts
  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    if (_userProfile == null) return;
    final updated = _userProfile!.copyWith(
      name: name.trim(),
      phone: phone.trim(),
    );
    if (!isDemoMode) {
      await _firestoreService!.saveUserProfile(updated);
    }
    _userProfile = updated;
    notifyListeners();
  }

  Future<void> addContact(EmergencyContact contact) async {
    if (isDemoMode) {
      _contacts = [
        ..._contacts,
        EmergencyContact(
          id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
          name: contact.name,
          email: contact.email,
          relationship: contact.relationship,
          createdAt: DateTime.now(),
        ),
      ];
      notifyListeners();
      return;
    }
    if (_firebaseUser == null) return;
    await _firestoreService!.addContact(_firebaseUser!.uid, contact);
  }

  Future<void> updateContact(EmergencyContact contact) async {
    if (isDemoMode) {
      _contacts = _contacts
          .map((c) => c.id == contact.id ? contact : c)
          .toList();
      notifyListeners();
      return;
    }
    if (_firebaseUser == null) return;
    await _firestoreService!.updateContact(_firebaseUser!.uid, contact);
  }

  Future<void> deleteContact(String contactId) async {
    if (isDemoMode) {
      _contacts = _contacts.where((c) => c.id != contactId).toList();
      notifyListeners();
      return;
    }
    if (_firebaseUser == null) return;
    await _firestoreService!.deleteContact(_firebaseUser!.uid, contactId);
  }

  // Safety Settings & Monitoring
  Future<bool> requestRequiredPermissions() async {
    final locationPerm = await _locationService.requestLocationPermission();
    await Permission.notification.request();
    return locationPerm.name == 'always' || locationPerm.name == 'whileInUse';
  }

  void _onReceiveTaskData(Object data) {
    if (data is Map && data['trigger'] != null) {
      final triggerName = data['trigger'] as String;
      final trigger = SosTriggerType.values.firstWhere(
        (e) => e.name == triggerName,
        orElse: () => SosTriggerType.phoneDrop,
      );
      _handleSensorTrigger(trigger);
    }
  }

  Future<bool> startSafetyMonitoring({bool skipPermissionPrompt = false}) async {
    if (kIsWeb) {
      // Web browsers do not allow background sensor monitoring outside the tab
      return false;
    }

    if (!_settings.dropDetectionEnabled && !_settings.shakeDetectionEnabled) {
      return false;
    }

    if (!skipPermissionPrompt) {
      final hasLoc = await _locationService.hasLocationPermission();
      if (!hasLoc) {
        final granted = await requestRequiredPermissions();
        if (!granted) return false;
      }
    }

    _settings = _settings.copyWith(monitoringActive: true);
    await _settingsStorage.saveSettings(_settings);

    if (Platform.isAndroid) {
      // Run inside Android Foreground Service so drop/shake works even when minimized
      await _backgroundService.start(
        dropEnabled: _settings.dropDetectionEnabled,
        shakeEnabled: _settings.shakeDetectionEnabled,
      );
    } else {
      _startSensorStreams();
      await _notificationService.showMonitoringActiveNotification(
        dropEnabled: _settings.dropDetectionEnabled,
        shakeEnabled: _settings.shakeDetectionEnabled,
      );
    }

    notifyListeners();
    return true;
  }

  void _startSensorStreams() {
    _sensorService.startMonitoring(
      dropEnabled: _settings.dropDetectionEnabled,
      shakeEnabled: _settings.shakeDetectionEnabled,
      sensitivity: _settings.sensitivity,
      onTrigger: _handleSensorTrigger,
    );
  }

  Future<void> stopSafetyMonitoring() async {
    _sensorService.stopMonitoring();
    await _backgroundService.stop();
    _settings = _settings.copyWith(monitoringActive: false);
    await _settingsStorage.saveSettings(_settings);
    if (!kIsWeb) {
      await _notificationService.cancelMonitoringNotification();
    }
    notifyListeners();
  }

  Future<void> updateSettings(SafetySettings newSettings) async {
    _settings = newSettings;
    await _settingsStorage.saveSettings(_settings);

    if (!newSettings.dropDetectionEnabled &&
        !newSettings.shakeDetectionEnabled) {
      await stopSafetyMonitoring();
      return;
    }

    if (_settings.monitoringActive) {
      if (!kIsWeb && Platform.isAndroid) {
        await _backgroundService.updateConfig(
          dropEnabled: _settings.dropDetectionEnabled,
          shakeEnabled: _settings.shakeDetectionEnabled,
          sensitivity: _settings.sensitivity,
        );
      } else {
        _sensorService.updateConfig(
          dropEnabled: _settings.dropDetectionEnabled,
          shakeEnabled: _settings.shakeDetectionEnabled,
          sensitivity: _settings.sensitivity,
        );
        await _notificationService.showMonitoringActiveNotification(
          dropEnabled: _settings.dropDetectionEnabled,
          shakeEnabled: _settings.shakeDetectionEnabled,
        );
      }
    }
    notifyListeners();
  }

  // SOS Triggers
  void _handleSensorTrigger(SosTriggerType triggerType) {
    if (_isSosScreenActive || _isSendingSos) return;
    _startCountdown(triggerType: triggerType, isTest: false);
    onNavigateToSosScreen?.call();
  }

  /// Immediate SOS triggered from the red SOS button
  Future<void> triggerImmediateManualSos() async {
    if (_isSendingSos) return;
    _countdownTimer?.cancel();
    _isSosScreenActive = true;
    _isTestSos = false;
    _activeTriggerType = SosTriggerType.manual;
    _remainingSeconds = 0;
    _lastSosResultMessage = null;
    _lastSosSucceeded = null;
    notifyListeners();

    await confirmAndSendSos();
  }

  /// Test SOS mode: runs countdown without sending any real email
  void triggerTestSos() {
    _startCountdown(triggerType: SosTriggerType.manual, isTest: true);
  }

  void _startCountdown({
    required SosTriggerType triggerType,
    required bool isTest,
  }) {
    _countdownTimer?.cancel();
    _isSosScreenActive = true;
    _isSendingSos = false;
    _isTestSos = isTest;
    _activeTriggerType = triggerType;
    _remainingSeconds = _settings.countdownSeconds;
    _lastSosResultMessage = null;
    _lastSosSucceeded = null;

    _vibrateAlert();
    if (!kIsWeb) {
      _notificationService.showSosAlertNotification(
        title: isTest
            ? 'Test SOS Countdown Started'
            : '${triggerType.label} Detected!',
        body: 'Sending SOS in $_remainingSeconds seconds unless cancelled.',
      );
    }

    // Pre-fetch GPS location during countdown
    _locationService.getCurrentLocation().then((loc) {
      _lastLocation = loc;
      notifyListeners();
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      if (_remainingSeconds <= 1) {
        timer.cancel();
        _remainingSeconds = 0;
        notifyListeners();
        await confirmAndSendSos();
      } else {
        _remainingSeconds--;
        notifyListeners();
      }
    });

    notifyListeners();
  }

  Future<void> _vibrateAlert() async {
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        Vibration.vibrate(pattern: [0, 350, 200, 350]);
      }
    } catch (_) {}
  }

  Future<void> cancelCountdown() async {
    _countdownTimer?.cancel();
    _isSosScreenActive = false;
    _isSendingSos = false;

    if (!_isTestSos && (_firebaseUser != null || isDemoMode)) {
      final cancelledAlert = SosAlert(
        id: isDemoMode ? 'demo-${DateTime.now().millisecondsSinceEpoch}' : '',
        triggerType: _activeTriggerType,
        timestamp: DateTime.now(),
        latitude: _lastLocation?.latitude,
        longitude: _lastLocation?.longitude,
        mapsUrl: _lastLocation?.mapsUrl,
        recipients: _contacts.map((c) => c.email).toList(),
        status: 'cancelled',
        isTest: false,
        message: 'User marked themselves safe before countdown ended.',
      );
      if (isDemoMode) {
        _alerts = [cancelledAlert, ..._alerts];
      } else {
        await _firestoreService!.logAlert(_firebaseUser!.uid, cancelledAlert);
      }
    }

    notifyListeners();
  }

  Future<void> confirmAndSendSos() async {
    if (_isSendingSos) return;
    _countdownTimer?.cancel();
    _isSendingSos = true;
    _remainingSeconds = 0;
    notifyListeners();

    final location = await _locationService.getCurrentLocation();
    _lastLocation = location;

    final profile = _userProfile ??
        UserProfile(
          uid: _firebaseUser?.uid ?? '',
          name: _firebaseUser?.displayName ?? 'AuraSafe User',
          phone: '',
          email: _firebaseUser?.email ?? '',
        );

    if (isDemoMode) {
      final recipients = _contacts.map((c) => c.email).toList();
      final demoAlert = SosAlert(
        id: 'demo-${DateTime.now().millisecondsSinceEpoch}',
        triggerType: _activeTriggerType,
        timestamp: DateTime.now(),
        latitude: location.latitude,
        longitude: location.longitude,
        mapsUrl: location.mapsUrl,
        recipients: recipients,
        status: _isTestSos ? 'test' : 'sent',
        isTest: _isTestSos,
        message: _isTestSos
            ? 'Simulated Test SOS in UI Preview Mode.'
            : 'Demo SOS preview (${recipients.length} contact(s)). Connect Firebase to send real emails.',
      );
      _alerts = [demoAlert, ..._alerts];
      _isSendingSos = false;
      _lastSosSucceeded = true;
      _lastSosResultMessage = _isTestSos
          ? 'Test SOS completed safely. No emails were sent.'
          : 'UI Preview: SOS alert logged (${recipients.length} contact(s)). Connect Firebase to send real emails.';
      notifyListeners();
      return;
    }

    final result = await _sosService!.sendEmergencyAlert(
      profile: profile,
      contacts: _contacts,
      triggerType: _activeTriggerType,
      location: location,
      isTest: _isTestSos,
    );

    if (_firebaseUser != null) {
      await _firestoreService!.logAlert(_firebaseUser!.uid, result.alert);
    }

    _isSendingSos = false;
    _lastSosSucceeded = _isTestSos ? true : result.emailSent;
    _lastSosResultMessage = result.statusMessage;

    if (!kIsWeb) {
      await _notificationService.showSosAlertNotification(
        title: _isTestSos
            ? 'Test SOS Completed'
            : (result.emailSent ? 'SOS Email Sent' : 'SOS Alert Issue'),
        body: result.statusMessage,
      );
    }

    notifyListeners();
  }

  void closeSosScreen() {
    _countdownTimer?.cancel();
    _isSosScreenActive = false;
    _isSendingSos = false;
    _lastSosResultMessage = null;
    _lastSosSucceeded = null;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (!kIsWeb) {
      FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    }
    _authSub?.cancel();
    _contactsSub?.cancel();
    _alertsSub?.cancel();
    _countdownTimer?.cancel();
    _sensorService.stopMonitoring();
    super.dispose();
  }
}
