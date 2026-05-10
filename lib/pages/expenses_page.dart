import 'package:flutter/material.dart';
import '../services/hive_service.dart';
import '../models/expense.dart';
import '../utils/currency_utils.dart';
import 'package:universal_html/html.dart' as html;

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  late Stream<dynamic> _expensesStream;
  late Stream<dynamic> _budgetsStream;
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All Categories';
  String _dateFilter = 'all'; // all | week | month | year
  final Set<String> _selectedExpenseIds = {};

  @override
  void initState() {
    super.initState();
    _expensesStream = HiveService.watchExpenses();
    _budgetsStream = HiveService.watchBudgets();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) {
      return 'Today';
    } else if (dateOnly == yesterday) {
      return 'Yesterday';
    } else {
      final daysDiff = today.difference(dateOnly).inDays;
      return '$daysDiff days ago';
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.fastfood;
      case 'travel':
        return Icons.local_taxi;
      case 'shopping':
        return Icons.shopping_cart;
      case 'bills':
        return Icons.receipt_long;
      case 'entertainment':
        return Icons.movie;
      default:
        return Icons.category;
    }
  }

  List<Expense> _getFilteredExpenses() {
    final query = _searchController.text.toLowerCase();
    var expenses = HiveService.getExpensesByFilter(_dateFilter);
    expenses = expenses.where((e) {
      final matchesCategory = _selectedCategory == 'All Categories' || e.category == _selectedCategory;
      final matchesSearch = query.isEmpty || e.note.toLowerCase().contains(query) || e.category.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
    expenses.sort((a, b) => b.date.compareTo(a.date));
    return expenses;
  }

  void _exportCsv() {
    final csv = HiveService.exportExpensesToCsv();
    final blob = html.Blob([csv], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    html.AnchorElement(href: url)
      ..setAttribute('download', 'expenses_export.csv')
      ..click();
    html.Url.revokeObjectUrl(url);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('CSV exported!')),
    );
  }

  double _getTotalExpenses(List<Expense> expenses) {
    return expenses.fold(0, (sum, expense) => sum + expense.amount);
  }

  List<String> _getAvailableCategories() {
    final budgets = HiveService.getAllBudgets().map((b) => b.name).toList();
    final hasUncategorized = HiveService.getAllExpenses().any((e) => e.category == 'Uncategorized');
    
    final categories = ['All Categories', ...budgets];
    if (hasUncategorized && !categories.contains('Uncategorized')) {
      categories.add('Uncategorized');
    }
    return categories;
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = 'All Categories';
    });
  }

  Future<void> _deleteExpense(String expenseId) async {
    await HiveService.deleteExpense(expenseId);
  }

  void _toggleSelection(String expenseId) {
    setState(() {
      if (_selectedExpenseIds.contains(expenseId)) {
        _selectedExpenseIds.remove(expenseId);
      } else {
        _selectedExpenseIds.add(expenseId);
      }
    });
  }

  Future<void> _deleteSelectedExpenses() async {
    for (String id in _selectedExpenseIds) {
      await HiveService.deleteExpense(id);
    }
    setState(() {
      _selectedExpenseIds.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<dynamic>(
        stream: _expensesStream,
        builder: (context, _) {
          return StreamBuilder<dynamic>(
            stream: _budgetsStream,
            builder: (context, _) {
              final categories = _getAvailableCategories();
              if (!categories.contains(_selectedCategory)) {
                _selectedCategory = 'All Categories';
              }
              
              final filteredExpenses = _getFilteredExpenses();
              final totalExpenses = _getTotalExpenses(filteredExpenses);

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
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedExpenseIds.isNotEmpty
                          ? '${_selectedExpenseIds.length} Selected'
                          : 'Expenses',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Color(0xFF333333)),
                    ),
                    if (_selectedExpenseIds.isNotEmpty)
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.grey),
                            onPressed: () => setState(() => _selectedExpenseIds.clear()),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Color(0xFFef4444)),
                            onPressed: _deleteSelectedExpenses,
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          IconButton(
                            onPressed: _exportCsv,
                            icon: const Icon(Icons.download, color: Color(0xFF6C63FF)),
                            tooltip: 'Export CSV',
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('Total:', style: TextStyle(fontSize: 14, color: Color(0xFF666666))),
                              Text(
                                CurrencyUtils.format(totalExpenses),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF6C63FF)),
                              ),
                            ],
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 20),

                // Search Input
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search expenses...',
                    hintStyle: const TextStyle(color: Color(0xFFcccccc)),
                    prefixIcon:
                        const Icon(Icons.search, color: Color(0xFF999999)),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFFe0e0e0),
                        width: 1,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Date Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      {'label': 'All', 'value': 'all'},
                      {'label': 'This Week', 'value': 'week'},
                      {'label': 'This Month', 'value': 'month'},
                      {'label': 'This Year', 'value': 'year'},
                    ].map((chip) {
                      final isSelected = _dateFilter == chip['value'];
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(chip['label']!),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _dateFilter = chip['value']!),
                          selectedColor: const Color(0xFF6C63FF).withOpacity(0.15),
                          checkmarkColor: const Color(0xFF6C63FF),
                          labelStyle: TextStyle(
                            color: isSelected ? const Color(0xFF6C63FF) : const Color(0xFF666666),
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),

                // Filter Row

                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFe0e0e0)),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: DropdownButton<String>(
                          value: _selectedCategory,
                          isExpanded: true,
                          underline: Container(),
                          items: categories
                              .map(
                                (cat) => DropdownMenuItem(
                                    value: cat, child: Text(cat)),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setState(() {
                                _selectedCategory = value;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _clearFilters,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFe0e0e0)),
                        ),
                        child: const Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF666666),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Expenses List
                if (filteredExpenses.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        HiveService.getAllExpenses().isEmpty
                            ? 'No expenses yet. Add one to get started!'
                            : 'No expenses found matching your filters.',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF999999),
                        ),
                      ),
                    ),
                  )
                else
                  ...(filteredExpenses.map((expense) {
                    final isSelected = _selectedExpenseIds.contains(expense.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onLongPress: () => _toggleSelection(expense.id),
                        onTap: () {
                          if (_selectedExpenseIds.isNotEmpty) {
                            _toggleSelection(expense.id);
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF667eea).withOpacity(0.05) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF667eea) : const Color(0xFFF0F0F0),
                              width: isSelected ? 2 : 1,
                            ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: const Color(0xFF6C63FF)
                                      .withOpacity(0.1),
                                  child: Icon(
                                    _getCategoryIcon(expense.category),
                                    color: const Color(0xFF6C63FF),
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
                                          fontSize: 16,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                      Text(
                                        expense.note,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '₹${expense.amount.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 18,
                                    color: Color(0xFF6C63FF),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _getDateLabel(expense.date),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF999999),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      expense.paymentMethod,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF999999),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => _deleteExpense(expense.id),
                                      child: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: Color(0xFFef4444),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList()),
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

