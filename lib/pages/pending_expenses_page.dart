import 'dart:async';

import 'package:flutter/material.dart';
import '../services/hive_service.dart';
import '../models/expense.dart';
import '../utils/category_utils.dart';

class PendingExpensesPage extends StatefulWidget {
  const PendingExpensesPage({super.key});

  @override
  State<PendingExpensesPage> createState() => _PendingExpensesPageState();
}

class _PendingExpensesPageState extends State<PendingExpensesPage> {
  late List<Expense> _pending;
  StreamSubscription<dynamic>? _subscription;

  @override
  void initState() {
    super.initState();
    _pending = _loadPending();
    _subscription = HiveService.watchPendingExpenses().listen((_) {
      if (mounted) {
        setState(() {
          _pending = _loadPending();
        });
      }
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  List<Expense> _loadPending() {
    final list = HiveService.getAllPendingExpenses();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Pending Expenses',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF667eea),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _pending.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea).withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.inbox_rounded,
                      size: 40,
                      color: Color(0xFF667eea),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'All caught up!',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF333333),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'No pending SMS-detected expenses.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF888888)),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              itemCount: _pending.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final expense = _pending[index];
                return _PendingCard(
                  expense: expense,
                  timeAgo: _timeAgo(expense.date),
                );
              },
            ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  final Expense expense;
  final String timeAgo;

  const _PendingCard({required this.expense, required this.timeAgo});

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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                // SMS icon badge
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
      ),
    );
  }
}
