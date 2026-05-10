import 'dart:isolate';
import 'dart:ui';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'sms_parser_service.dart';
import 'hive_service.dart';
import '../models/expense.dart';

import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class NotificationHandler {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Only run on Android
    if (kIsWeb || !Platform.isAndroid) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);
    
    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationClick,
    );

    // Request permission to post notifications (required for Android 13+)
    await _notificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();

    // Initialize listener
    await NotificationsListener.initialize();
    
    bool? isRunning = await NotificationsListener.isRunning;
    if (isRunning != true) {
      await NotificationsListener.startService(
        foreground: false,
        title: "Expense Tracker",
        description: "Listening for bank messages...",
      );
    }

    NotificationsListener.receivePort?.listen((msg) {
      if (msg is NotificationEvent) {
        _callback(msg);
      }
    });
  }

  static void _callback(NotificationEvent event) {
    try {
      if (event.packageName == null) return;
      
      // Ignore our own notifications
      if (event.packageName!.contains('flutter_expense_tracker')) return;

      final expense = SmsParserService.parseNotification(event.title ?? '', event.text ?? '');
      if (expense != null) {
        _showQuickCategorizeNotification(expense);
      }
    } catch (e) {
      debugPrint('Error in notification callback: $e');
    }
  }

  static Future<void> _showQuickCategorizeNotification(Expense expense) async {
    final budgets = HiveService.getAllBudgets();
    
    // Create action buttons for top categories
    List<AndroidNotificationAction> actions = budgets.take(3).map((b) {
      return AndroidNotificationAction(
        'cat_${b.name}_${expense.id}',
        b.name,
        showsUserInterface: false,
      );
    }).toList();

    // Add a general "Open App" or "Other" action
    actions.add(const AndroidNotificationAction('open_app', 'Categorize'));

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'expense_tracking',
      'Expense Detection',
      channelDescription: 'Notifications for auto-detected expenses',
      importance: Importance.max,
      priority: Priority.high,
      actions: actions,
    );

    final NotificationDetails notificationDetails =
        NotificationDetails(android: androidDetails);

    try {
      await _notificationsPlugin.show(
        expense.hashCode,
        'New Spend Detected: ₹${expense.amount}',
        'Spent at ${expense.note}. Tap to categorize.',
        notificationDetails,
        payload: '${expense.id}|${expense.amount}|${expense.note}',
      );
    } catch (e) {
      debugPrint('Failed to show notification: $e');
    }
    
    // Temporarily save to a "Pending" box or just keep in memory/payload
    // For now, let's just wait for user action.
  }

  static void _onNotificationClick(NotificationResponse response) async {
    if (response.actionId == null || response.actionId == 'open_app') {
      // Just open app
      return;
    }

    if (response.actionId!.startsWith('cat_')) {
      final parts = response.actionId!.split('_');
      final category = parts[1];
      final expenseId = parts[2];
      final payloadParts = response.payload?.split('|') ?? [];
      
      if (payloadParts.length >= 3) {
        final amount = double.parse(payloadParts[1]);
        final note = payloadParts[2];
        
        final expense = Expense(
          id: expenseId,
          amount: amount,
          category: category,
          note: note,
          date: DateTime.now(),
          paymentMethod: 'Auto-detected',
        );
        
        await HiveService.addExpense(expense);
      }
    }
  }
}
