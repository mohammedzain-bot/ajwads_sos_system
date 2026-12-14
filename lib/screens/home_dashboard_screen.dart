import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/sos_alert.dart';
import '../providers/safety_provider.dart';
import 'alert_history_screen.dart';
import 'emergency_sos_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenContacts;
  final VoidCallback onOpenSettings;

  const HomeDashboardScreen({
    super.key,
    required this.onOpenContacts,
    required this.onOpenSettings,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _toggleMonitoring(SafetyProvider provider) async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Background drop & shake detection is only supported on the Android mobile app, not in web browsers.',
          ),
        ),
      );
      return;
    }

    if (provider.isMonitoring) {
      await provider.stopSafetyMonitoring();
      return;
    }

    if (!provider.settings.dropDetectionEnabled &&
        !provider.settings.shakeDetectionEnabled) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enable Drop or Shake detection in Safety Settings first.',
          ),
        ),
      );
      widget.onOpenSettings();
      return;
    }

    // Ask for user permission with explicit explanation before enabling
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Enable Safety Monitoring?'),
        content: const Text(
          'AuraSafe needs Location permission to include your GPS coordinates '
          'in SOS alerts, and uses your phone\'s accelerometer & gyroscope '
          'while active to detect sudden drops or shakes.\n\n'
          'Note: Sensor detection cannot guarantee catching every emergency and '
          'may pause if Android suspends the app in the background.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Allow & Start'),
          ),
        ],
      ),
    );

    if (proceed != true) return;
    final started = await provider.startSafetyMonitoring();
    if (!started && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Location permission is required to enable safety monitoring.',
          ),
          backgroundColor: AppColors.emergency,
        ),
      );
    }
  }

  Future<void> _handleSosPressed(SafetyProvider provider) async {
    if (provider.contacts.isEmpty) {
      final goContacts = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No Emergency Contacts'),
          content: const Text(
            'You have not added any emergency email contacts yet. '
            'Add at least one trusted contact so SOS alerts can be delivered.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add Contacts'),
            ),
          ],
        ),
      );
      if (goContacts == true) {
        widget.onOpenContacts();
      }
      return;
    }

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => const EmergencySosScreen(),
      ),
    );
    await provider.triggerImmediateManualSos();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SafetyProvider>(
      builder: (context, provider, _) {
        final name = provider.userProfile?.name.isNotEmpty == true
            ? provider.userProfile!.name
            : 'Friend';
        final recentAlerts = provider.alerts.take(3).toList();
        final isMonitoring = provider.isMonitoring;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, $name',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Stay protected. Help is one tap away.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AlertHistoryScreen(),
                          ),
                        );
                      },
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.surfaceVariant,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.history_rounded),
                      tooltip: 'SOS Alert History',
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Visible Monitoring Status Card
                Card(
                  color: isMonitoring
                      ? AppColors.primary
                      : AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: isMonitoring
                                ? Colors.white.withValues(alpha: 0.18)
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isMonitoring
                                ? Icons.sensors_rounded
                                : Icons.sensors_off_rounded,
                            color: isMonitoring
                                ? AppColors.secondaryLight
                                : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMonitoring
                                    ? 'Safety Monitoring Active'
                                    : 'Monitoring Paused',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: isMonitoring
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isMonitoring
                                    ? 'Foreground service active (works when minimized)'
                                    : 'Tap switch to enable drop & shake alerts',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isMonitoring
                                      ? AppColors.secondaryLight
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isMonitoring,
                          activeThumbColor: AppColors.secondaryLight,
                          activeTrackColor: AppColors.primaryLight,
                          onChanged: (_) => _toggleMonitoring(provider),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Large Prominent Red SOS Button
                Center(
                  child: AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final scale = 1.0 + (_pulseController.value * 0.08);
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: scale,
                            child: Container(
                              width: 214,
                              height: 214,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.emergency.withValues(
                                  alpha: 0.14,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 184,
                            height: 184,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const RadialGradient(
                                colors: [
                                  AppColors.emergencyBright,
                                  AppColors.emergency,
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.emergency
                                      .withValues(alpha: 0.42),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => _handleSosPressed(provider),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.sos_rounded,
                                      size: 56,
                                      color: Colors.white,
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'TAP FOR SOS',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Drop & Shake Status Pills
                Row(
                  children: [
                    Expanded(
                      child: _StatusTile(
                        icon: Icons.phonelink_erase_rounded,
                        title: 'Drop Detection',
                        enabled: provider.settings.dropDetectionEnabled &&
                            isMonitoring,
                        configured: provider.settings.dropDetectionEnabled,
                        onTap: widget.onOpenSettings,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatusTile(
                        icon: Icons.vibration_rounded,
                        title: 'Shake Detection',
                        enabled: provider.settings.shakeDetectionEnabled &&
                            isMonitoring,
                        configured: provider.settings.shakeDetectionEnabled,
                        onTap: widget.onOpenSettings,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Emergency Contacts Shortcut
                Card(
                  child: ListTile(
                    onTap: widget.onOpenContacts,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    leading: CircleAvatar(
                      backgroundColor:
                          AppColors.secondary.withValues(alpha: 0.25),
                      child: const Icon(
                        Icons.group_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    title: const Text(
                      'Emergency Contacts',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      provider.contacts.isEmpty
                          ? 'No contacts added yet — tap to add'
                          : '${provider.contacts.length} trusted email contact(s) ready',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ),
                const SizedBox(height: 20),

                // Recent Emergency Alerts
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent Alerts',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AlertHistoryScreen(),
                          ),
                        );
                      },
                      child: const Text('View All'),
                    ),
                  ],
                ),
                if (recentAlerts.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: AppColors.primary.withValues(alpha: 0.7),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'No SOS alerts triggered yet. You can test the flow safely in Safety Settings.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...recentAlerts.map((alert) => _RecentAlertTile(alert: alert)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool enabled;
  final bool configured;
  final VoidCallback onTap;

  const _StatusTile({
    required this.icon,
    required this.title,
    required this.enabled,
    required this.configured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusText = enabled
        ? 'Active'
        : (configured ? 'Ready (Paused)' : 'Disabled');
    final badgeColor = enabled
        ? AppColors.success
        : (configured ? AppColors.warning : AppColors.textSecondary);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.primary, size: 24),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: badgeColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: badgeColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentAlertTile extends StatelessWidget {
  final SosAlert alert;
  const _RecentAlertTile({required this.alert});

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('MMM d, h:mm a').format(alert.timestamp);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: alert.isTest
              ? AppColors.surfaceVariant
              : AppColors.emergencySoft,
          child: Icon(
            alert.isTest ? Icons.science_outlined : Icons.warning_amber_rounded,
            color: alert.isTest ? AppColors.primary : AppColors.emergency,
          ),
        ),
        title: Text(
          '${alert.triggerType.label}${alert.isTest ? ' (Test)' : ''}',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(timeStr),
        trailing: Chip(
          label: Text(
            alert.status.toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppColors.surfaceVariant,
          side: BorderSide.none,
        ),
      ),
    );
  }
}
