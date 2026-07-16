import 'dart:io';
import 'package:flutter/material.dart';
import 'dashboard.dart';
import 'pages/add_expense_page.dart';
import 'pages/budget_page.dart';
import 'pages/expenses_page.dart';
import 'pages/more_page.dart';
import 'pages/pending_expenses_page.dart';
import 'services/hive_service.dart';
import 'services/notification_handler.dart';
import 'services/pending_expense_buffer.dart';
import 'models/expense.dart';

// Global navigator key so notification callbacks can push routes
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('[STARTUP] Initializing Hive...');
    await HiveService.initializeHive();
    debugPrint('[STARTUP] Hive initialized');

    // Flush any "Later" expenses that were buffered to file while the
    // app was completely killed (Hive can't be opened in background isolate).
    debugPrint('[STARTUP] Flushing pending expense buffer...');
    await PendingExpenseBuffer.flushToHive(Directory.systemTemp);
    debugPrint('[STARTUP] Pending expense buffer flushed');
  } catch (e, st) {
    debugPrint('[ERROR] Hive init failed: $e\n$st');
  }

  // Wire up the global navigator key before initializing notifications
  appNavigatorKey = navigatorKey;

  try {
    debugPrint('[STARTUP] Initializing NotificationHandler...');
    await NotificationHandler.initialize();
    debugPrint('[STARTUP] NotificationHandler initialized');
  } catch (e, st) {
    debugPrint('[ERROR] NotificationHandler init failed: $e\n$st');
  }

  // Handle cold-start from notification tap (app was fully closed)
  try {
    await NotificationHandler.checkNotificationLaunch();
  } catch (e) {
    debugPrint('[ERROR] checkNotificationLaunch failed: $e');
  }

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Expense Tracker',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF667eea),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF667eea),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      // Named routes — used by notification callbacks
      routes: {
        '/': (context) => const AppShell(),
        '/pending-expenses': (context) => const PendingExpensesPage(),
        '/add-expense': (context) {
          final expense =
              ModalRoute.of(context)?.settings.arguments as Expense?;
          return AddExpensePage(prefill: expense);
        },
      },
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const List<Widget> _pages = <Widget>[
    Dashboard(),
    ExpensesPage(),
    AddExpensePage(),
    BudgetPage(),
    MorePage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC).withOpacity(0.98),
          border: Border(
            top: BorderSide(
              color: const Color(0xFFE2E8F0).withOpacity(0.95),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.08),
              blurRadius: 40,
              offset: const Offset(0, -16),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: const Color(0xFF2563eb),
          unselectedItemColor: const Color(0xFF4b5563),
          selectedLabelStyle:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          unselectedLabelStyle:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(
                icon: Icon(Icons.receipt_long), label: 'Expenses'),
            BottomNavigationBarItem(
                icon: Icon(Icons.add_circle), label: 'Add'),
            BottomNavigationBarItem(
                icon: Icon(Icons.pie_chart), label: 'Budget'),
            BottomNavigationBarItem(
                icon: Icon(Icons.more_horiz), label: 'More'),
          ],
          onTap: _onItemTapped,
        ),
      ),
    );
  }
}
