import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/safety_provider.dart';

class EmergencySosScreen extends StatelessWidget {
  const EmergencySosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SafetyProvider>(
      builder: (context, provider, _) {
        final isSending = provider.isSendingSos;
        final resultMessage = provider.lastSosResultMessage;
        final isComplete = !isSending && resultMessage != null;
        final totalSeconds = provider.settings.countdownSeconds;
        final remaining = provider.remainingSeconds;
        final progress = totalSeconds > 0
            ? (remaining / totalSeconds).clamp(0.0, 1.0)
            : 0.0;

        return PopScope(
          canPop: isComplete,
          child: Scaffold(
            backgroundColor: provider.isTestSos
                ? AppColors.primaryDark
                : AppColors.emergency,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (provider.isTestSos)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.science_rounded, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'TEST MODE — No real emails will be sent',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),

                    // Center Status / Countdown
                    Center(
                      child: Column(
                        children: [
                          Text(
                            isSending
                                ? 'SENDING SOS ALERT...'
                                : isComplete
                                    ? (provider.lastSosSucceeded == true
                                        ? 'ALERT PROCESSED'
                                        : 'ALERT ISSUE')
                                    : '${provider.activeTriggerType.label.toUpperCase()} DETECTED',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 28),
                          if (!isComplete && !isSending)
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 170,
                                    height: 170,
                                    child: CircularProgressIndicator(
                                      value: progress,
                                      strokeWidth: 10,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.25),
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    '$remaining',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 56,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (isSending)
                            const SizedBox(
                              width: 90,
                              height: 90,
                              child: CircularProgressIndicator(
                                strokeWidth: 6,
                                color: Colors.white,
                              ),
                            )
                          else
                            Icon(
                              provider.lastSosSucceeded == true
                                  ? Icons.check_circle_rounded
                                  : Icons.error_outline_rounded,
                              size: 96,
                              color: Colors.white,
                            ),
                          const SizedBox(height: 24),
                          Text(
                            isSending
                                ? 'Acquiring GPS location and notifying emergency contacts...'
                                : isComplete
                                    ? resultMessage
                                    : 'Emergency email will be sent automatically when countdown reaches zero.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontSize: 15,
                            ),
                          ),
                          if (provider.lastLocation?.hasLocation == true) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'GPS: ${provider.lastLocation!.latitude!.toStringAsFixed(5)}, '
                                '${provider.lastLocation!.longitude!.toStringAsFixed(5)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),

                    // Action Buttons
                    if (!isComplete && !isSending) ...[
                      ElevatedButton.icon(
                        onPressed: () async {
                          await provider.cancelCountdown();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text(
                          "I'm Safe (Cancel)",
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: provider.confirmAndSendSos,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white, width: 1.8),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        icon: const Icon(Icons.send_rounded),
                        label: const Text(
                          'Send SOS Now',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ] else if (isComplete) ...[
                      ElevatedButton(
                        onPressed: () {
                          provider.closeSosScreen();
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.textPrimary,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
