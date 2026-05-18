import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import '../models/expense.dart';
import '../models/budget.dart';
import '../models/user.dart';
import '../models/recurring_expense.dart';

class HiveService {
  static const String expensesBox = 'expenses';
  static const String budgetsBox = 'budgets';
  static const String userBox = 'user';
  static const String settingsBox = 'settings';
  static const String recurringBox = 'recurring_expenses';
  static const String pendingBox = 'pending_expenses';

  // Initialize Hive and register adapters
  static Future<void> initializeHive() async {
    await Hive.initFlutter();

    // Only register adapters if they haven't been registered yet
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(ExpenseAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(BudgetAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(UserAdapter());
    }
    if (!Hive.isAdapterRegistered(3)) {
      Hive.registerAdapter(RecurringExpenseAdapter());
    }

    // Open boxes only if they're not already open
    if (!Hive.isBoxOpen(expensesBox)) await Hive.openBox<Expense>(expensesBox);
    if (!Hive.isBoxOpen(budgetsBox)) await Hive.openBox<Budget>(budgetsBox);
    if (!Hive.isBoxOpen(userBox)) await Hive.openBox<User>(userBox);
    if (!Hive.isBoxOpen(settingsBox)) await Hive.openBox(settingsBox);
    if (!Hive.isBoxOpen(recurringBox)) await Hive.openBox<RecurringExpense>(recurringBox);
    if (!Hive.isBoxOpen(pendingBox)) await Hive.openBox<Expense>(pendingBox);

    await processDueRecurringExpenses();
    await _initializeDefaultData();
  }

  // ============ SETTINGS HELPERS ============

  static T getSetting<T>(String key, {required T defaultValue}) {
    return Hive.box(settingsBox).get(key, defaultValue: defaultValue) as T;
  }

  static Future<void> saveSetting(String key, dynamic value) async {
    await Hive.box(settingsBox).put(key, value);
  }

  static Stream<dynamic> watchSettings() => Hive.box(settingsBox).watch();

  // ============ DEFAULT DATA ============

  static Future<void> _initializeDefaultData() async {
    final settings = Hive.box(settingsBox);
    if (settings.get('isInitialized', defaultValue: false)) return;

    // No dummy data added. Users start with a clean slate.
    
    await settings.put('isInitialized', true);
  }

  // ============ EXPENSE OPERATIONS ============

  static List<Expense> getAllExpenses() => Hive.box<Expense>(expensesBox).values.toList();

  static Future<void> addExpense(Expense expense) async =>
      Hive.box<Expense>(expensesBox).put(expense.id, expense);

  static Future<void> updateExpense(Expense expense) async =>
      Hive.box<Expense>(expensesBox).put(expense.id, expense);

  static Future<void> deleteExpense(String id) async =>
      Hive.box<Expense>(expensesBox).delete(id);

  static List<Expense> getExpensesByCategory(String category) =>
      Hive.box<Expense>(expensesBox).values.where((e) => e.category == category).toList();

  static List<Expense> getExpensesByDateRange(DateTime start, DateTime end) =>
      Hive.box<Expense>(expensesBox).values
          .where((e) => e.date.isAfter(start) && e.date.isBefore(end))
          .toList();

  /// Date filter used by the Expenses page chips
  static List<Expense> getExpensesByFilter(String filter) {
    final now = DateTime.now();
    final DateTime start;
    switch (filter) {
      case 'week':
        start = now.subtract(const Duration(days: 7));
        break;
      case 'month':
        start = DateTime(now.year, now.month, 1);
        break;
      case 'year':
        start = DateTime(now.year, 1, 1);
        break;
      default:
        return getAllExpenses();
    }
    return getExpensesByDateRange(start, now.add(const Duration(days: 1)));
  }

  static double getTotalSpent() =>
      Hive.box<Expense>(expensesBox).values.fold(0, (s, e) => s + e.amount);

  static double getTotalSpentThisMonth() {
    final now = DateTime.now();
    return Hive.box<Expense>(expensesBox).values
        .where((e) => e.date.year == now.year && e.date.month == now.month)
        .fold(0, (s, e) => s + e.amount);
  }

  static double getTotalSpentInCategory(String category) =>
      Hive.box<Expense>(expensesBox).values
          .where((e) => e.category == category)
          .fold(0, (s, e) => s + e.amount);

  static double getTotalSpentInCategoryThisMonth(String category) {
    final now = DateTime.now();
    return Hive.box<Expense>(expensesBox).values
        .where((e) => e.category == category && e.date.year == now.year && e.date.month == now.month)
        .fold(0, (s, e) => s + e.amount);
  }

  static List<Expense> getRecentExpenses(int limit) {
    final all = Hive.box<Expense>(expensesBox).values.toList();
    all.sort((a, b) => b.date.compareTo(a.date));
    return all.take(limit).toList();
  }

  static List<Expense> searchExpenses(String query) {
    final q = query.toLowerCase();
    return Hive.box<Expense>(expensesBox).values
        .where((e) => e.note.toLowerCase().contains(q) || e.category.toLowerCase().contains(q))
        .toList();
  }

  /// Daily totals for last [days] days — used for bar charts
  static List<Map<String, dynamic>> getDailyTotals(int days) {
    final now = DateTime.now();
    return List.generate(days, (i) {
      final day = now.subtract(Duration(days: days - 1 - i));
      final total = Hive.box<Expense>(expensesBox).values
          .where((e) => e.date.year == day.year && e.date.month == day.month && e.date.day == day.day)
          .fold<double>(0, (s, e) => s + e.amount);
      return {'date': day, 'total': total};
    });
  }

  /// Category totals for current month — used for pie chart
  static Map<String, double> getCategoryTotalsThisMonth() {
    final now = DateTime.now();
    final Map<String, double> totals = {};
    for (var e in Hive.box<Expense>(expensesBox).values) {
      if (e.date.year == now.year && e.date.month == now.month) {
        totals[e.category] = (totals[e.category] ?? 0) + e.amount;
      }
    }
    return totals;
  }

  /// Monthly totals for last [months] months — used for line chart
  static List<Map<String, dynamic>> getMonthlyTotals(int months) {
    final now = DateTime.now();
    return List.generate(months, (i) {
      final month = DateTime(now.year, now.month - (months - 1 - i), 1);
      final total = Hive.box<Expense>(expensesBox).values
          .where((e) => e.date.year == month.year && e.date.month == month.month)
          .fold<double>(0, (s, e) => s + e.amount);
      return {'month': month, 'total': total};
    });
  }

  /// Generates CSV string from all expenses
  static String exportExpensesToCsv() {
    final expenses = getAllExpenses();
    expenses.sort((a, b) => b.date.compareTo(a.date));
    final buffer = StringBuffer();
    buffer.writeln('Date,Category,Amount,Note,Payment Method');
    for (var e in expenses) {
      final date = '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}';
      buffer.writeln('$date,${e.category},${e.amount.toStringAsFixed(2)},${e.note.replaceAll(',', ';')},${e.paymentMethod}');
    }
    return buffer.toString();
  }

  // ============ BUDGET OPERATIONS ============

  static double getEffectiveBudgetLimit(Budget budget) {
    if (!budget.rollover) return budget.limit;

    final now = DateTime.now();
    int pastMonths = (now.year - budget.createdDate.year) * 12 + now.month - budget.createdDate.month;
    
    if (pastMonths <= 0) return budget.limit;

    double pastAllowable = budget.limit * pastMonths;
    double pastSpent = Hive.box<Expense>(expensesBox).values
        .where((e) => e.category == budget.name && e.date.isBefore(DateTime(now.year, now.month, 1)) && !e.date.isBefore(DateTime(budget.createdDate.year, budget.createdDate.month, 1)))
        .fold<double>(0, (sum, e) => sum + e.amount);
    
    double surplus = pastAllowable - pastSpent;
    if (surplus < 0) surplus = 0; // Only rollover surplus
    
    return budget.limit + surplus;
  }

  static List<Budget> getAllBudgets() => Hive.box<Budget>(budgetsBox).values.toList();

  static Future<void> addBudget(Budget budget) async =>
      Hive.box<Budget>(budgetsBox).put(budget.id, budget);

  static Future<void> updateBudget(Budget budget) async =>
      Hive.box<Budget>(budgetsBox).put(budget.id, budget);

  static Future<void> deleteBudget(String budgetId) async {
    final box = Hive.box<Budget>(budgetsBox);
    final budget = box.get(budgetId);
    if (budget != null) {
      final expBox = Hive.box<Expense>(expensesBox);
      final toUpdate = expBox.values
          .where((e) => e.category.toLowerCase() == budget.name.toLowerCase())
          .toList();
      for (var e in toUpdate) {
        await expBox.put(e.id, Expense(
          id: e.id, amount: e.amount, category: 'Uncategorized',
          note: e.note, date: e.date, paymentMethod: e.paymentMethod,
        ));
      }
    }
    await box.delete(budgetId);
  }

  static Budget? getBudgetByName(String name) {
    try {
      return Hive.box<Budget>(budgetsBox).values.firstWhere((b) => b.name == name);
    } catch (_) {
      return null;
    }
  }

  // ============ RECURRING EXPENSE OPERATIONS ============

  static List<RecurringExpense> getAllRecurringExpenses() =>
      Hive.box<RecurringExpense>(recurringBox).values.toList();

  static Future<void> _ensureBudgetExists(String category, double defaultLimit) async {
    final box = Hive.box<Budget>(budgetsBox);
    final exists = box.values.any((b) => b.name == category);
    if (!exists) {
      final newBudget = Budget(
        id: const Uuid().v4(),
        name: category,
        limit: defaultLimit,
        createdDate: DateTime.now(),
        rollover: false,
      );
      await box.put(newBudget.id, newBudget);
    }
  }

  static Future<void> addRecurringExpense(RecurringExpense item) async {
    await _ensureBudgetExists(item.category, item.amount);
    await Hive.box<RecurringExpense>(recurringBox).put(item.id, item);
    await processDueRecurringExpenses();
  }

  static Future<void> updateRecurringExpense(RecurringExpense item) async {
    await _ensureBudgetExists(item.category, item.amount);
    await Hive.box<RecurringExpense>(recurringBox).put(item.id, item);
    await processDueRecurringExpenses();
  }

  static Future<void> deleteRecurringExpense(String id) async =>
      Hive.box<RecurringExpense>(recurringBox).delete(id);

  static Stream<dynamic> watchRecurring() =>
      Hive.box<RecurringExpense>(recurringBox).watch();

  static Future<void> processDueRecurringExpenses() async {
    final box = Hive.box<RecurringExpense>(recurringBox);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    for (var item in box.values.toList()) {
      if (!item.isActive) continue;
      
      DateTime due = DateTime(item.nextDueDate.year, item.nextDueDate.month, item.nextDueDate.day);
      
      // Process if due today or in the past
      while (!due.isAfter(today)) {
        final expense = Expense(
          id: const Uuid().v4(),
          amount: item.amount,
          category: item.category,
          note: item.description.isNotEmpty ? item.description : item.name,
          date: due,
          paymentMethod: 'Auto',
        );
        await Hive.box<Expense>(expensesBox).put(expense.id, expense);
        
        // Calculate next due date
        if (item.frequency == 'weekly') {
          due = due.add(const Duration(days: 7));
        } else if (item.frequency == 'monthly') {
          due = DateTime(due.year, due.month + 1, due.day);
        } else { // yearly
          due = DateTime(due.year + 1, due.month, due.day);
        }
        
        // Update the recurring item in the box
        await box.put(item.id, item.copyWith(nextDueDate: due));
      }
    }
  }

  static double getMonthlyRecurringAmount(String category) {
    return Hive.box<RecurringExpense>(recurringBox).values
        .where((e) => e.isActive && e.category == category && e.frequency == 'monthly')
        .fold(0, (sum, e) => sum + e.amount);
  }

  // ============ USER OPERATIONS ============

  static User? getCurrentUser() => Hive.box<User>(userBox).get('currentUser');

  static Future<void> updateCurrentUser(User user) async =>
      Hive.box<User>(userBox).put('currentUser', user);

  // ============ STREAM WATCHERS ============

  static Stream<dynamic> watchExpenses() => Hive.box<Expense>(expensesBox).watch();
  static Stream<dynamic> watchBudgets() => Hive.box<Budget>(budgetsBox).watch();
  static Stream<dynamic> watchUser() => Hive.box<User>(userBox).watch();

  // ============ PENDING EXPENSES (SMS-detected, deferred with "Later") ============

  static List<Expense> getAllPendingExpenses() =>
      Hive.isBoxOpen(pendingBox)
          ? Hive.box<Expense>(pendingBox).values.toList()
          : [];

  static Future<void> savePendingExpense(Expense expense) async {
    try {
      if (!Hive.isBoxOpen(pendingBox)) {
        await Hive.openBox<Expense>(pendingBox);
      }
      final box = Hive.box<Expense>(pendingBox);
      await box.put(expense.id, expense);
      debugPrint('[HiveService] Pending expense saved: ${expense.id}');
      // Note: Don't call compact() here as it doesn't trigger watch() stream events
      // Hive will handle optimization in the background
    } catch (e) {
      debugPrint('[HiveService] Error saving pending expense: $e');
      rethrow;
    }
  }

  static Future<void> deletePendingExpense(String id) async {
    if (!Hive.isBoxOpen(pendingBox)) return;
    await Hive.box<Expense>(pendingBox).delete(id);
  }

  static Stream<dynamic> watchPendingExpenses() {
    if (!Hive.isBoxOpen(pendingBox)) return const Stream.empty();
    return Hive.box<Expense>(pendingBox).watch();
  }

  // Debug method to verify pending expenses
  static void debugLogPendingExpenses() {
    if (!Hive.isBoxOpen(pendingBox)) {
      debugPrint('[HiveService] Pending box is NOT open');
      return;
    }
    final box = Hive.box<Expense>(pendingBox);
    final pending = box.values.toList();
    debugPrint('[HiveService] ========== PENDING EXPENSES DEBUG ==========');
    debugPrint('[HiveService] Total pending: ${pending.length}');
    for (var expense in pending) {
      debugPrint('[HiveService]   - ID: ${expense.id}, Amount: ₹${expense.amount}, Date: ${expense.date}');
    }
    debugPrint('[HiveService] =============================================');
  }

  // ============ UTILITY ============

  static Future<void> clearAllData() async {
    await Hive.box<Expense>(expensesBox).clear();
    await Hive.box<Budget>(budgetsBox).clear();
    await Hive.box<User>(userBox).clear();
    await Hive.box<RecurringExpense>(recurringBox).clear();
    await Hive.box(settingsBox).clear();
    // Re-initialize flag if we want it to potentially re-run default data 
    // (though we've disabled dummy data now, it's good practice)
    await Hive.box(settingsBox).put('isInitialized', true);
  }
}
