import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/app_theme.dart';
import '../providers/safety_provider.dart';

class AlertHistoryScreen extends StatelessWidget {
  const AlertHistoryScreen({super.key});

  Future<void> _openMapsUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SOS Alert History'),
      ),
      body: Consumer<SafetyProvider>(
        builder: (context, provider, _) {
          final alerts = provider.alerts;
          if (alerts.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 56,
                      color: AppColors.primaryLight,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No Alert History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Triggered SOS alerts and Test SOS runs will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: alerts.length,
            itemBuilder: (context, index) {
              final alert = alerts[index];
              final formattedDate =
                  DateFormat('EEE, MMM d, yyyy • h:mm a').format(alert.timestamp);

              final Color statusColor;
              switch (alert.status) {
                case 'sent':
                  statusColor = AppColors.success;
                  break;
                case 'test':
                  statusColor = AppColors.primary;
                  break;
                case 'cancelled':
                  statusColor = AppColors.warning;
                  break;
                default:
                  statusColor = AppColors.emergency;
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${alert.triggerType.label}${alert.isTest ? ' (Test)' : ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              alert.status.toUpperCase(),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      if (alert.recipients.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Recipients: ${alert.recipients.join(', ')}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                      if (alert.latitude != null && alert.longitude != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Location: ${alert.latitude!.toStringAsFixed(5)}, ${alert.longitude!.toStringAsFixed(5)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                      if (alert.mapsUrl != null) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => _openMapsUrl(alert.mapsUrl!),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: const Icon(Icons.map_outlined, size: 18),
                          label: const Text('Open in Google Maps'),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
