import 'package:flutter/material.dart';
import 'profile_page.dart';
import 'analytics_page.dart';
import 'recurring_page.dart';
import '../services/sms_parser_service.dart';
import '../services/hive_service.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;
import 'package:flutter_notification_listener/flutter_notification_listener.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  void _navigateTo(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => page),
    );
  }

  void _showTestParserDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Test SMS Parser'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste a bank SMS below to see if the app can extract the details correctly.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'e.g. Rs. 500 debited from Acct XX1234...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            onPressed: () {
              final result = SmsParserService.parseNotification('Test', controller.text);
              if (result == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No transaction detected in this text.')),
                );
              } else {
                showDialog(
                  context: context,
                  builder: (ctx2) => AlertDialog(
                    title: const Text('Detection Result'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _resultRow('Amount:', '₹${result.amount}'),
                        _resultRow('Merchant:', result.note),
                        _resultRow('Mode:', result.paymentMethod),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx2), child: const Text('Got it')),
                    ],
                  ),
                );
              }
            },
            child: const Text('Test Pattern'),
          ),
        ],
      ),
    );
  }

  Widget _resultRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontSize: 14, color: Colors.blue)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('More'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildMoreTile(
              context,
              icon: Icons.person,
              title: 'Profile & Settings',
              subtitle: 'Manage your profile and app preferences',
              onTap: () => _navigateTo(context, const ProfilePage()),
            ),
            const SizedBox(height: 12),
            _buildMoreTile(
              context,
              icon: Icons.bar_chart,
              title: 'Analytics',
              subtitle: 'View detailed charts and spending trends',
              onTap: () => _navigateTo(context, const AnalyticsPage()),
            ),
            const SizedBox(height: 12),
            _buildMoreTile(
              context,
              icon: Icons.repeat,
              title: 'Recurring Expenses',
              subtitle: 'Manage your subscriptions and automated bills',
              onTap: () => _navigateTo(context, const RecurringPage()),
            ),
            const SizedBox(height: 12),
            if (!kIsWeb && Platform.isAndroid) ...[
              _buildMoreTile(
                context,
                icon: Icons.notifications_active,
                title: 'Notification Access',
                subtitle: 'Check if auto-tracking is enabled',
                onTap: () async {
                  bool? has = await NotificationsListener.hasPermission;
                  if (has == false) {
                    await NotificationsListener.openPermissionSettings();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Notification Access is Enabled!')),
                    );
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
            _buildMoreTile(
              context,
              icon: Icons.bug_report,
              title: 'Test SMS Parser',
              subtitle: 'Paste a bank SMS to test detection',
              onTap: () => _showTestParserDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreTile(BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF667eea).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF667eea), size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF666666),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFFcccccc)),
          ],
        ),
      ),
    );
  }
}
