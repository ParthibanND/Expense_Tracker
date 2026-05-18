import 'dart:async';
import 'package:flutter/material.dart';
import 'services/hive_service.dart';
import 'utils/category_utils.dart';
import 'models/expense.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  late Stream<dynamic> _expensesStream;
  late Stream<dynamic> _budgetsStream;
  late Stream<dynamic> _pendingStream;

  // Manual refresh counter – bumped by the polling timer so the
  // StreamBuilder rebuilds even when Hive.watch() doesn't fire
  // (background isolate writes).
  int _pendingRefreshKey = 0;
  Timer? _pendingPollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _expensesStream = HiveService.watchExpenses();
    _budgetsStream = HiveService.watchBudgets();
    _pendingStream = HiveService.watchPendingExpenses();

    // Poll every 2 seconds so we catch background "Later" saves quickly.
    _pendingPollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) setState(() => _pendingRefreshKey++);
    });
  }

  @override
  void dispose() {
    _pendingPollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Refresh immediately when the app returns to the foreground
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() => _pendingRefreshKey++);
    }
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return 'Today';
    if (dateOnly == yesterday) return 'Yesterday';
    final daysDiff = today.difference(dateOnly).inDays;
    return '$daysDiff days ago';
  }

  // ── Show the pending-expenses bottom sheet ──────────────────────────────
  void _showPendingSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PendingExpensesSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<dynamic>(
        stream: _budgetsStream,
        builder: (context, budgetSnapshot) {
          return StreamBuilder<dynamic>(
            stream: _expensesStream,
            builder: (context, snapshot) {
              final totalSpent = HiveService.getTotalSpentThisMonth();
              final budgets = HiveService.getAllBudgets();
              double totalBudgetLimit = 0;
              for (var budget in budgets) {
                totalBudgetLimit += budget.limit;
              }
              final budgetProgress =
                  totalBudgetLimit > 0 ? (totalSpent / totalBudgetLimit) * 100 : 0;
              final recentTransactions = HiveService.getRecentExpenses(4);

              // Read pending count on every build (timer bumps _pendingRefreshKey)
              final pendingCount =
                  HiveService.getAllPendingExpenses().length + _pendingRefreshKey * 0;

              return SingleChildScrollView(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 80,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Top row: title + bell icon ────────────────────────
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Dashboard',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1a1a2e),
                            ),
                          ),
                        ),
                        // Bell with badge — opens bottom sheet, NOT a new page
                        GestureDetector(
                          onTap: () => _showPendingSheet(context),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF667eea)
                                      .withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.notifications_outlined,
                                  color: Color(0xFF667eea),
                                  size: 22,
                                ),
                              ),
                              if (pendingCount > 0)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFef4444),
                                      shape: BoxShape.circle,
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 18,
                                      minHeight: 18,
                                    ),
                                    child: Text(
                                      '$pendingCount',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ── Gradient Summary Card ─────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF667eea).withOpacity(0.2),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₹${totalSpent.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 36,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Spent this month',
                            style: TextStyle(
                                color: Colors.white70, fontSize: 16),
                          ),
                          const SizedBox(height: 16),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: budgetProgress / 100,
                              minHeight: 6,
                              backgroundColor:
                                  Colors.white.withOpacity(0.3),
                              valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${budgetProgress.toStringAsFixed(0)}% of ₹${totalBudgetLimit.toStringAsFixed(0)} budget',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ── Insight Card ──────────────────────────────────────
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        budgetProgress < 80
                            ? 'You\'re on track with your expenses!'
                            : budgetProgress < 100
                                ? 'You\'re approaching your budget limit!'
                                : 'You\'ve exceeded your budget!',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF333333),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ── Recent Transactions ───────────────────────────────
                    const Text(
                      'Recent Transactions',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const SizedBox(height: 12),

                    if (recentTransactions.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No expenses yet'),
                        ),
                      )
                    else
                      ...recentTransactions.map((expense) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: Colors.grey.shade100, width: 1),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor:
                                      CategoryUtils.getCategoryColor(
                                              expense.category)
                                          .withOpacity(0.1),
                                  child: Icon(
                                    CategoryUtils.getCategoryIcon(
                                        expense.category),
                                    color: CategoryUtils.getCategoryColor(
                                        expense.category),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        expense.category,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                      Text(
                                        expense.note,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                      Text(
                                        _getDateLabel(expense.date),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF999999),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₹${expense.amount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: Color(0xFF6C63FF),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Bottom-sheet overlay that shows pending expenses right on the home page
// ═══════════════════════════════════════════════════════════════════════════════
class _PendingExpensesSheet extends StatelessWidget {
  const _PendingExpensesSheet();

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF8FAFC),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // ── Drag handle ──────────────────────────────────────────
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),

              // ── Title ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFF667eea).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_outlined,
                        color: Color(0xFF667eea),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Pending Expenses',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1a1a2e),
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(Icons.close,
                          color: Color(0xFF999999), size: 22),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ── List ─────────────────────────────────────────────────
              Expanded(
                child: StreamBuilder<dynamic>(
                  stream: HiveService.watchPendingExpenses(),
                  builder: (context, _) {
                    final pending = HiveService.getAllPendingExpenses()
                      ..sort((a, b) => b.date.compareTo(a.date));

                    if (pending.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                color: const Color(0xFF667eea)
                                    .withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.inbox_rounded,
                                size: 34,
                                color: Color(0xFF667eea),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'All caught up!',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF333333),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'No pending SMS-detected expenses.',
                              style: TextStyle(
                                  fontSize: 13, color: Color(0xFF888888)),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      itemCount: pending.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final expense = pending[index];
                        return _PendingCardInSheet(
                          expense: expense,
                          timeAgo: _timeAgo(expense.date),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Single pending card inside the bottom sheet ──────────────────────────────
class _PendingCardInSheet extends StatelessWidget {
  final Expense expense;
  final String timeAgo;

  const _PendingCardInSheet({required this.expense, required this.timeAgo});

  @override
  Widget build(BuildContext context) {
    final color = CategoryUtils.getCategoryColor(expense.category);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF667eea).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sms_outlined,
                        size: 12, color: Color(0xFF667eea)),
                    SizedBox(width: 4),
                    Text(
                      'SMS Detected',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF667eea),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                timeAgo,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF999999)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Amount + merchant
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.receipt_long_rounded,
                  color: color,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '₹${expense.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1a1a2e),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      expense.note,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF666666),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 12),

          // Action buttons
          Row(
            children: [
              // Dismiss
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await HiveService.deletePendingExpense(expense.id);
                  },
                  icon: const Icon(Icons.delete_outline,
                      size: 16, color: Color(0xFFef4444)),
                  label: const Text(
                    'Dismiss',
                    style: TextStyle(color: Color(0xFFef4444)),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFef4444)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Add
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // close the sheet
                    Navigator.of(context).pushNamed(
                      '/add-expense',
                      arguments: expense,
                    );
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Expense'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
