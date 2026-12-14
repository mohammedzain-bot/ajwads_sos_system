import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/safety_provider.dart';
import 'emergency_sos_screen.dart';

class SafetySettingsScreen extends StatelessWidget {
  const SafetySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Safety Settings'),
      ),
      body: Consumer<SafetyProvider>(
        builder: (context, provider, _) {
          final settings = provider.settings;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Sensor Detection Toggles
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      value: settings.dropDetectionEnabled,
                      activeThumbColor: AppColors.primary,
                      secondary: const Icon(
                        Icons.phonelink_erase_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Automatic Phone Drop Detection',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Detects sudden free-fall and impact using accelerometer & gyroscope',
                      ),
                      onChanged: (val) => provider.updateSettings(
                        settings.copyWith(dropDetectionEnabled: val),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      value: settings.shakeDetectionEnabled,
                      activeThumbColor: AppColors.primary,
                      secondary: const Icon(
                        Icons.vibration_rounded,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Shake Detection',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Triggers SOS countdown when phone is shaken vigorously',
                      ),
                      onChanged: (val) => provider.updateSettings(
                        settings.copyWith(shakeDetectionEnabled: val),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Sensitivity Configuration
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detection Sensitivity',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Adjust sensitivity to reduce false alarms during daily use.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SegmentedButton<DetectionSensitivity>(
                        segments: DetectionSensitivity.values
                            .map(
                              (s) => ButtonSegment<DetectionSensitivity>(
                                value: s,
                                label: Text(s.label),
                              ),
                            )
                            .toList(),
                        selected: {settings.sensitivity},
                        onSelectionChanged: (selected) {
                          provider.updateSettings(
                            settings.copyWith(sensitivity: selected.first),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      Text(
                        settings.sensitivity.description,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Countdown Duration
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'SOS Countdown Duration',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Chip(
                            label: Text(
                              '${settings.countdownSeconds} sec',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            backgroundColor: AppColors.surfaceVariant,
                            side: BorderSide.none,
                          ),
                        ],
                      ),
                      const Text(
                        'Time allowed to cancel an automatic alert before sending.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Slider(
                        value: settings.countdownSeconds.toDouble(),
                        min: AppConstants.minCountdownSeconds.toDouble(),
                        max: AppConstants.maxCountdownSeconds.toDouble(),
                        divisions: AppConstants.maxCountdownSeconds -
                            AppConstants.minCountdownSeconds,
                        label: '${settings.countdownSeconds}s',
                        activeColor: AppColors.primary,
                        onChanged: (value) {
                          provider.updateSettings(
                            settings.copyWith(countdownSeconds: value.round()),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Test SOS Mode
              Card(
                color: AppColors.surfaceVariant,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.science_rounded, color: AppColors.primary),
                          SizedBox(width: 10),
                          Text(
                            'Test SOS Safely',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Simulates the SOS countdown and GPS check without sending any real email to your contacts.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () {
                          provider.triggerTestSos();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              fullscreenDialog: true,
                              builder: (_) => const EmergencySosScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Run Test SOS'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Important Safety Disclaimer
              Card(
                color: AppColors.warningSoft,
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: AppColors.warning),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          AppConstants.sensorDisclaimer,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
