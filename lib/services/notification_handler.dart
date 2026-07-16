import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter_notification_listener/flutter_notification_listener.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive/hive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'dart:io' show Platform;
import 'sms_parser_service.dart';
import 'hive_service.dart';
import 'app_notification_service.dart';
import 'pending_expense_buffer.dart';
import '../models/expense.dart';

// ─── Global navigator key ─────────────────────────────────────────────────────
// Set from main.dart so we can navigate from outside the widget tree.
GlobalKey<NavigatorState>? appNavigatorKey;

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    if (response.actionId == 'later') {
      final SendPort? uiPort = IsolateNameServer.lookupPortByName('ui_isolate_port');
      if (uiPort != null) {
        // App is alive in foreground/background. Route write to UI isolate
        // to prevent Hive concurrent file corruption and memory cache bugs.
        uiPort.send({'action': 'save_pending', 'payload': response.payload});
      } else {
        // App is completely killed — Hive cannot be safely opened in this
        // background isolate (file locks, platform channel failures).  Instead,
        // write the raw payload to a file buffer.  It will be picked up on next
        // cold-start in main.dart → PendingExpenseBuffer.flushToHive().
        final dir = Directory.systemTemp;
        await PendingExpenseBuffer.appendPayload(
          directory: dir,
          payload: response.payload ?? '',
        );
        debugPrint('[NotificationHandler] App killed — buffered "Later" payload to file');
      }
    }
  } catch (e) {
    debugPrint('[NotificationHandler] Background handler error: $e');
  }
}

// ─── Global Notification Listener Callback ──────────────────────────────────
// This runs in a separate background isolate when a notification arrives.
// It replaces the default isolate port mechanism, which drops events when
// the app is fully killed.
@pragma('vm:entry-point')
void globalNotificationCallback(NotificationEvent evt) async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[NotificationHandler] globalNotificationCallback received event');
  await NotificationHandler.initializeLocalNotifications();
  NotificationHandler._onBankNotification(evt);
}

class NotificationHandler {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  /// The ReceivePort that lives in the UI isolate.
  /// Background isolates send 'save_pending' messages here so that Hive
  /// writes happen in the correct isolate and the watch() stream fires.
  static ReceivePort? _uiReceivePort;

  /// Register (or re-register) the UI isolate port so the background
  /// 'Later' handler can find it via IsolateNameServer.
  static void registerUiIsolatePort() {
    _uiReceivePort?.close();
    IsolateNameServer.removePortNameMapping('ui_isolate_port');

    _uiReceivePort = ReceivePort();
    IsolateNameServer.registerPortWithName(
        _uiReceivePort!.sendPort, 'ui_isolate_port');

    _uiReceivePort!.listen((message) async {
      if (message is Map && message['action'] == 'save_pending') {
        debugPrint('[NotificationHandler] UI port received save_pending');
        await _savePendingFromPayload(message['payload'] as String?);

        // Nudge the watch() stream so PendingExpensesPage rebuilds
        try {
          final box = Hive.box<Expense>('pending_expenses');
          final last = box.values.isNotEmpty ? box.values.last : null;
          if (last != null) await box.put(last.id, last);
        } catch (_) {}

        // Show in-app snackbar
        final ctx = appNavigatorKey?.currentContext;
        if (ctx != null && ctx.mounted) {
          AppNotificationService.showTopNotification(
            ctx,
            message: 'Saved to inbox',
            actionLabel: 'View',
            onAction: () {
              appNavigatorKey?.currentState
                  ?.pushNamed('/pending-expenses');
            },
          );
        }
      }
    });
    debugPrint('[NotificationHandler] UI isolate port registered');
  }

  static Future<void> initializeLocalNotifications() async {
    try {
      const AndroidInitializationSettings initSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      await _notificationsPlugin.initialize(
        const InitializationSettings(android: initSettings),
        onDidReceiveNotificationResponse: _onForegroundAction,
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );
      debugPrint('[NotificationHandler] Local notifications initialized');
    } catch (e) {
      debugPrint('[NotificationHandler] Local init error: $e');
    }
  }

  // ─── Initialization ─────────────────────────────────────────────────────────

  static Future<void> initialize() async {
    if (kIsWeb || !Platform.isAndroid) return;

    // Register the UI port FIRST so background callbacks can find us
    registerUiIsolatePort();

    await initializeLocalNotifications();

    try {
      await _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('[NotificationHandler] Permission error: $e');
    }

    try {
      // 1. Initialize the plugin FIRST — this registers the
      //    callbackDispatcher in the current Dart VM so the background
      //    isolate can resolve classes correctly. Pass our custom global callback.
      await NotificationsListener.initialize(
        callbackHandle: globalNotificationCallback,
      );
      debugPrint('[NotificationHandler] NotificationsListener.initialize() OK');

      // 2. Check permission
      final hasAccess = await NotificationsListener.hasPermission;
      debugPrint('[NotificationHandler] Notification Access granted: $hasAccess');

      if (hasAccess != true) {
        debugPrint('[NotificationHandler] ⚠️  Notification Access NOT granted!');
        debugPrint('[NotificationHandler]    → Go to Settings → Apps → Special Access → Notification Access');
        debugPrint('[NotificationHandler]    → Enable "Expense Tracker"');
      }

      // 3. Start the service only if it isn't already running.
      //    Using foreground: true keeps the background Flutter engine
      //    alive so it can receive notification events reliably.
      final isRunning = await NotificationsListener.isRunning;
      debugPrint('[NotificationHandler] Listener service running: $isRunning');
      if (isRunning != true) {
        await NotificationsListener.startService(
          foreground: true,
          title: 'Expense Tracker',
          description: 'Listening for bank messages…',
        );
        debugPrint('[NotificationHandler] Listener service started (foreground)');
      }

      debugPrint('[NotificationHandler] NotificationsListener ready & listening');
      HiveService.debugLogPendingExpenses();
    } catch (e, st) {
      debugPrint('[NotificationHandler] Listener error: $e');
      debugPrint('[NotificationHandler] Stack: $st');
    }
  }

  /// Call after Hive + NotificationHandler.initialize() in main().
  /// Handles cold-start: user tapped "Add" while app was fully closed.
  static Future<void> checkNotificationLaunch() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      HiveService.debugLogPendingExpenses();
      
      final details =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (details == null ||
          !details.didNotificationLaunchApp ||
          details.notificationResponse == null) return;

      final response = details.notificationResponse!;
      debugPrint(
          '[NotificationHandler] Cold launch — action=${response.actionId}');

      if (response.actionId == 'add') {
        final expense = _expenseFromPayload(response.payload);
        if (expense != null) {
          // Navigate to pre-filled Add Expense page after a short delay so
          // the widget tree is fully mounted.
          await Future.delayed(const Duration(milliseconds: 400));
          appNavigatorKey?.currentState?.pushNamed(
            '/add-expense',
            arguments: expense,
          );
        }
      } else if (response.actionId == 'later') {
        await _savePendingFromPayload(response.payload);
      }
    } catch (e) {
      debugPrint('[NotificationHandler] checkNotificationLaunch error: $e');
    }
  }

  // ─── Bank notification → show expense notification ─────────────────────────

  static void _onBankNotification(NotificationEvent event) {
    try {
      debugPrint('[NotificationHandler] ========================================');
      debugPrint('[NotificationHandler] INCOMING NOTIFICATION');
      debugPrint('[NotificationHandler]   Package : ${event.packageName}');
      debugPrint('[NotificationHandler]   Title   : ${event.title}');
      debugPrint('[NotificationHandler]   Text    : ${event.text}');
      debugPrint('[NotificationHandler] ========================================');

      if (event.packageName == null) {
        debugPrint('[NotificationHandler] ✗ Skipped: packageName is null');
        return;
      }
      if (event.packageName!.contains('flutter_expense_tracker')) {
        debugPrint('[NotificationHandler] ✗ Skipped: own notification');
        return;
      }

      final expense =
          SmsParserService.parseNotification(event.title ?? '', event.text ?? '');

      if (expense != null) {
        debugPrint('[NotificationHandler] ✓ MATCH — amount ₹${expense.amount}, note: ${expense.note}');
        showExpenseNotification(expense);
      } else {
        debugPrint('[NotificationHandler] ✗ No transaction pattern found in text');
      }
    } catch (e) {
      debugPrint('[NotificationHandler] Bank notification error: $e');
    }
  }

  /// Check whether the Notification Listener service has permission.
  /// Can be called from the UI to show a warning if access is missing.
  static Future<bool> hasNotificationAccess() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final hasPermission = await NotificationsListener.hasPermission;
      return hasPermission == true;
    } catch (_) {
      return false;
    }
  }

  /// Open the Android Notification Access settings page so the user
  /// can grant the permission.
  static Future<void> openNotificationAccessSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await NotificationsListener.openPermissionSettings();
    } catch (e) {
      debugPrint('[NotificationHandler] Could not open settings: $e');
    }
  }

  // ─── Show the "Add / Later" notification ───────────────────────────────────

  static Future<void> showExpenseNotification(Expense expense) async {
    // Encode full expense in payload so it survives cold-start
    final payload = jsonEncode({
      'id': expense.id,
      'amount': expense.amount,
      'category': expense.category,
      'note': expense.note,
      'date': expense.date.toIso8601String(),
      'paymentMethod': expense.paymentMethod,
    });

    const androidDetails = AndroidNotificationDetails(
      'expense_tracking',
      'Expense Detection',
      channelDescription: 'Notifications for auto-detected expenses',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      playSound: true,
      showWhen: true,
      onlyAlertOnce: false,
      actions: [
        AndroidNotificationAction(
          'add',
          'Add',
          showsUserInterface: true, // opens app
        ),
        AndroidNotificationAction(
          'later',
          'Later',
          showsUserInterface: false, // stays silent
        ),
      ],
    );

    try {
      await _notificationsPlugin.show(
        expense.hashCode,
        'New Spend Detected ₹${expense.amount.toStringAsFixed(0)}',
        expense.note,
        const NotificationDetails(android: androidDetails),
        payload: payload,
      );
      debugPrint('[NotificationHandler] Notification shown: ${expense.id}');
    } catch (e) {
      debugPrint('[NotificationHandler] Failed to show notification: $e');
    }
  }

  // ─── Foreground action handler ──────────────────────────────────────────────

  static void _onForegroundAction(NotificationResponse response) {
    // Fire off the async work without blocking the callback
    _onForegroundActionAsync(response);
  }

  static Future<void> _onForegroundActionAsync(NotificationResponse response) async {
    debugPrint('[NotificationHandler] ========================================');
    debugPrint('[NotificationHandler] FOREGROUND ACTION TRIGGERED');
    debugPrint('[NotificationHandler] Action ID: ${response.actionId}');
    debugPrint('[NotificationHandler] Payload: ${response.payload}');
    debugPrint('[NotificationHandler] ========================================');
    
    if (response.actionId == 'add' || response.actionId == null) {
      // Either "Add" button was clicked, or notification itself was tapped
      final expense = _expenseFromPayload(response.payload);
      if (expense != null) {
        debugPrint('[NotificationHandler] Parsed expense: ${expense.id}, amount: ${expense.amount}');
        
        // Use a small delay to ensure navigator is ready
        Future.delayed(const Duration(milliseconds: 200), () {
          final nav = appNavigatorKey?.currentState;
          debugPrint('[NotificationHandler] Navigator available: ${nav != null}');
          
          if (nav != null) {
            try {
              debugPrint('[NotificationHandler] Attempting navigation...');
              nav.pushNamed(
                '/add-expense',
                arguments: expense,
              );
              debugPrint('[NotificationHandler] ✓ Navigation successful');
            } catch (e, st) {
              debugPrint('[NotificationHandler] ✗ Navigation error: $e');
              debugPrint('[NotificationHandler] Stack: $st');
              
              // Fallback: Try using the navigator from context
              try {
                final context = appNavigatorKey?.currentContext;
                if (context != null && context.mounted) {
                  Navigator.of(context).pushNamed(
                    '/add-expense',
                    arguments: expense,
                  );
                  debugPrint('[NotificationHandler] ✓ Fallback navigation successful');
                }
              } catch (e2) {
                debugPrint('[NotificationHandler] ✗ Fallback navigation also failed: $e2');
              }
            }
          } else {
            debugPrint('[NotificationHandler] ✗ Navigator is null!');
          }
        });
      } else {
        debugPrint('[NotificationHandler] ✗ Failed to parse expense from payload');
      }
    } else if (response.actionId == 'later') {
      final expense = _expenseFromPayload(response.payload);
      if (expense != null) {
        // Properly await the save operation to ensure data is persisted
        await _savePendingFromPayload(response.payload);

        // Force the Hive watch() stream to emit by re-putting the same
        // expense.  When the "Later" action runs with
        // showsUserInterface: false the write may happen in a background
        // isolate whose events are invisible to the UI's watch stream.
        try {
          final box = Hive.box<Expense>('pending_expenses');
          final existing = box.get(expense.id);
          if (existing != null) {
            await box.put(expense.id, existing);
          }
        } catch (_) {}

        // Show in-app notification
        final context = appNavigatorKey?.currentContext;
        if (context != null && context.mounted) {
          AppNotificationService.showTopNotification(
            context,
            message: 'Saved to inbox • ₹${expense.amount.toStringAsFixed(0)}',
            actionLabel: 'View',
            onAction: () {
              // No separate page; the bell icon bottom-sheet on
              // the Dashboard will show the new item automatically.
            },
          );
        }
      }
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  static Expense? _expenseFromPayload(String? payload) {
    if (payload == null || payload.isEmpty) {
      debugPrint('[NotificationHandler] Empty payload received');
      return null;
    }
    try {
      debugPrint('[NotificationHandler] Parsing payload: $payload');
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final expense = Expense(
        id: map['id'] as String,
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] as String,
        note: map['note'] as String,
        date: DateTime.parse(map['date'] as String),
        paymentMethod: map['paymentMethod'] as String,
      );
      debugPrint('[NotificationHandler] Parsed expense successfully: ${expense.id}, amount: ${expense.amount}');
      return expense;
    } catch (e) {
      debugPrint('[NotificationHandler] Payload parse error: $e');
      debugPrint('[NotificationHandler] Failed payload: $payload');
      return null;
    }
  }

  static Future<void> _savePendingFromPayload(String? payload) async {
    final expense = _expenseFromPayload(payload);
    if (expense == null) return;
    try {
      await HiveService.savePendingExpense(expense);
      debugPrint('[NotificationHandler] Saved to pending inbox: ${expense.id}');
    } catch (e) {
      debugPrint('[NotificationHandler] Could not save pending: $e');
    }
  }
}
