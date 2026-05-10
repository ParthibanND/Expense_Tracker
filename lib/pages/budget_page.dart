import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/hive_service.dart';
import '../models/budget.dart';
import '../utils/category_utils.dart';
import '../utils/currency_utils.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  Stream<dynamic> _budgetsStream = HiveService.watchBudgets();
  Stream<dynamic> _expensesStream = HiveService.watchExpenses();

  @override
  void initState() {
    super.initState();
  }

  Color _getProgressColor(double percentage) {
    if (percentage < 50) return const Color(0xFF10b981); // Green
    if (percentage < 80) return const Color(0xFFf59e0b); // Orange
    return const Color(0xFFef4444); // Red
  }

  double _getProgressPercentage(double spent, double limit) {
    return limit > 0 ? (spent / limit) * 100 : 0;
  }

  double _getTotalSpentInCategory(String category) {
    return HiveService.getTotalSpentInCategoryThisMonth(category);
  }

  Future<void> _showEditBudgetDialog(Budget budget) async {
    final controller = TextEditingController(text: budget.limit.toStringAsFixed(0));
    bool rollover = budget.rollover;
    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: Text('Edit ${budget.name} Budget'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: false),
                    decoration: const InputDecoration(
                      labelText: 'Monthly limit',
                      prefixText: '₹',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Rollover Surplus'),
                    subtitle: const Text('Carry over unspent budget to next month', style: TextStyle(fontSize: 12)),
                    value: rollover,
                    onChanged: (val) => setStateDialog(() => rollover = val),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final newValue = double.tryParse(controller.text.replaceAll(',', '').trim());
                    if (newValue != null && newValue > 0) {
                      final updatedBudget = budget.copyWith(limit: newValue, rollover: rollover);
                      await HiveService.updateBudget(updatedBudget);
                      if (mounted) {
                        Navigator.of(context).pop();
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _showAddBudgetDialog() async {
    final nameController = TextEditingController();
    final limitController = TextEditingController();
    String? errorMessage;
    
    final existingBudgets = HiveService.getAllBudgets().map((b) => b.name.toLowerCase()).toSet();
    const allSuggestions = ['Food', 'Travel', 'Shopping', 'Bills', 'Entertainment', 'Healthcare', 'Education', 'Salary', 'Groceries'];
    final availableSuggestions = allSuggestions.where((s) => !existingBudgets.contains(s.toLowerCase())).toList();
    
    bool isCustom = availableSuggestions.isEmpty;
    String? selectedSuggestion = availableSuggestions.isNotEmpty ? availableSuggestions.first : null;
    bool rollover = false;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Add Budget Category'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          errorMessage!,
                          style: const TextStyle(color: Colors.red, fontSize: 14),
                        ),
                      ),
                    
                    if (availableSuggestions.isNotEmpty) ...[
                      const Text('Suggested:', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: Colors.grey)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...availableSuggestions.map((suggestion) {
                            return ChoiceChip(
                              label: Text(suggestion),
                              selected: !isCustom && selectedSuggestion == suggestion,
                              onSelected: (selected) {
                                if (selected) {
                                  setStateDialog(() {
                                    isCustom = false;
                                    selectedSuggestion = suggestion;
                                    errorMessage = null;
                                  });
                                }
                              },
                            );
                          }),
                          ChoiceChip(
                            label: const Text('+ Custom'),
                            selected: isCustom,
                            onSelected: (selected) {
                              if (selected) {
                                setStateDialog(() {
                                  isCustom = true;
                                  errorMessage = null;
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (isCustom)
                      TextField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Custom Category Name'),
                        textCapitalization: TextCapitalization.words,
                      ),
                    
                    if (isCustom) const SizedBox(height: 12),
                    
                    TextField(
                      controller: limitController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Monthly limit',
                        prefixText: '₹',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Rollover Surplus'),
                      subtitle: const Text('Carry over unspent budget to next month', style: TextStyle(fontSize: 12)),
                      value: rollover,
                      onChanged: (val) => setStateDialog(() => rollover = val),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final name = isCustom ? nameController.text.trim() : selectedSuggestion ?? '';
                    final limit = double.tryParse(limitController.text.replaceAll(',', '').trim());
                    
                    if (name.isEmpty) {
                      setStateDialog(() => errorMessage = 'Please enter a category name.');
                      return;
                    }
                    if (limit == null || limit <= 0) {
                      setStateDialog(() => errorMessage = 'Please enter a valid limit.');
                      return;
                    }

                    if (isCustom) {
                      final exists = HiveService.getAllBudgets().any((b) => b.name.toLowerCase() == name.toLowerCase());
                      if (exists) {
                        setStateDialog(() => errorMessage = 'Category "$name" already exists!');
                        return;
                      }
                    }

                    final newBudget = Budget(
                      id: const Uuid().v4(),
                      name: name,
                      limit: limit,
                      createdDate: DateTime.now(),
                      rollover: rollover,
                    );
                    await HiveService.addBudget(newBudget);
                    if (mounted) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  Future<void> _showDeleteConfirmationDialog(Budget budget) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Budget'),
          content: Text('Are you sure you want to delete the "${budget.name}" budget?\n\nAll existing expenses in this category will be moved to "Uncategorized".'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                await HiveService.deleteBudget(budget.id);
                if (mounted) {
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<dynamic>(
        stream: _budgetsStream,
        builder: (context, snapshot) {
          return StreamBuilder<dynamic>(
            stream: _expensesStream,
            builder: (context, expenseSnapshot) {
              final budgets = HiveService.getAllBudgets();

              double totalBudget = 0;
              double totalSpent = 0;

              for (var budget in budgets) {
                totalBudget += HiveService.getEffectiveBudgetLimit(budget);
                totalSpent += _getTotalSpentInCategory(budget.name);
              }

              final totalRemaining = totalBudget - totalSpent;
              final budgetPercentage =
                  totalBudget > 0 ? (totalSpent / totalBudget) * 100 : 0.0;

              return Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)]
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 24,
                    bottom: 80,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Monthly Budget',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          IconButton(
                            onPressed: _showAddBudgetDialog,
                            icon: const Icon(Icons.add_circle),
                            color: Colors.white,
                            iconSize: 32,
                            tooltip: 'Add Budget Category',
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Summary Card
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            // Summary Items
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Total Budget',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF666666),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${totalBudget.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF333333),
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Spent',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF666666),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${totalSpent.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFef4444),
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Remaining',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF666666),
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '₹${totalRemaining.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF10b981),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            const Divider(
                                color: Color(0xFFe5e7eb), height: 1),
                            const SizedBox(height: 20),

                            // Overall Progress Bar
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          value: budgetPercentage / 100,
                                          minHeight: 8,
                                          backgroundColor:
                                              const Color(0xFFe5e7eb),
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            _getProgressColor(
                                                budgetPercentage),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${budgetPercentage.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF666666),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // By Category Title
                      const Text(
                        'By Category',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Budget Items
                      if (budgets.isEmpty && _getTotalSpentInCategory('Uncategorized') == 0)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: Text(
                              'No budgets configured yet',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        )
                      else ...[
                        ...budgets.map((budget) {
                          final spent = _getTotalSpentInCategory(budget.name);
                          final effectiveLimit = HiveService.getEffectiveBudgetLimit(budget);
                          final recurringMonthly = HiveService.getMonthlyRecurringAmount(budget.name);
                          final percentage =
                              _getProgressPercentage(spent, effectiveLimit);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        CategoryUtils.getCategoryIcon(budget.name),
                                        size: 28,
                                        color: CategoryUtils.getCategoryColor(budget.name),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              budget.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                                color: Color(0xFF333333),
                                              ),
                                            ),
                                            Text(
                                              '${CurrencyUtils.symbol}${spent.toStringAsFixed(0)} of ${CurrencyUtils.symbol}${effectiveLimit.toStringAsFixed(0)}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF666666),
                                              ),
                                            ),
                                            if (recurringMonthly > 0)
                                              Text(
                                                'Monthly Recurring: ${CurrencyUtils.format(recurringMonthly)}',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.deepPurple.withOpacity(0.7),
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _showEditBudgetDialog(budget),
                                        icon: const Icon(
                                          Icons.edit,
                                          color: Color(0xFF6C63FF),
                                          size: 20,
                                        ),
                                        tooltip: 'Edit budget limit',
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _showDeleteConfirmationDialog(budget),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          color: Color(0xFFef4444),
                                          size: 20,
                                        ),
                                        tooltip: 'Delete budget',
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: percentage / 100,
                                            minHeight: 8,
                                            backgroundColor:
                                                const Color(0xFFe5e7eb),
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              _getProgressColor(percentage),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${percentage.toStringAsFixed(0)}%',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        if (_getTotalSpentInCategory('Uncategorized') > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        CategoryUtils.getCategoryIcon('Uncategorized'),
                                        size: 28,
                                        color: CategoryUtils.getCategoryColor('Uncategorized'),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'Uncategorized',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 16,
                                                color: Color(0xFF333333),
                                              ),
                                            ),
                                            Text(
                                              '₹${_getTotalSpentInCategory('Uncategorized').toStringAsFixed(0)} spent',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF666666),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: const LinearProgressIndicator(
                                            value: 1.0,
                                            minHeight: 8,
                                            backgroundColor: Color(0xFFe5e7eb),
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                              Color(0xFF9E9E9E), // Neutral grey
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Untracked',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF666666),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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

