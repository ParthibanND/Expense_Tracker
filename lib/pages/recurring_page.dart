import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/hive_service.dart';
import '../models/recurring_expense.dart';
import '../utils/category_utils.dart';
import '../utils/currency_utils.dart';

class RecurringPage extends StatefulWidget {
  const RecurringPage({super.key});

  @override
  State<RecurringPage> createState() => _RecurringPageState();
}

class _RecurringPageState extends State<RecurringPage> {
  static const List<String> _monthNames = [
    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  
  @override
  void initState() {
    super.initState();
    _refreshRecurring();
  }

  Future<void> _refreshRecurring() async {
    await HiveService.processDueRecurringExpenses();
    if (mounted) setState(() {});
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final descController = TextEditingController();
    String? selectedCategory;
    String frequency = 'monthly';
    String? errorMessage;

    final budgets = HiveService.getAllBudgets();
    List<String> availableCategories = budgets.map((b) => b.name).toList();
    if (availableCategories.isEmpty) {
      availableCategories = ['Subscriptions', 'Bills'];
    }
    selectedCategory = availableCategories.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Add Recurring Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name (e.g. Netflix)'),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description (Optional)'),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'Amount', prefixText: CurrencyUtils.symbol),
                ),
                const SizedBox(height: 12),
                const Text('Category', style: TextStyle(fontSize: 13, color: Colors.grey)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: selectedCategory,
                  items: availableCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setD(() => selectedCategory = v),
                ),
                const SizedBox(height: 12),
                const Text('Frequency', style: TextStyle(fontSize: 13, color: Colors.grey)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: frequency,
                  items: const [
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                  ],
                  onChanged: (v) => setD(() => frequency = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final amount = double.tryParse(amountController.text.trim());
                if (name.isEmpty) { setD(() => errorMessage = 'Please enter a name.'); return; }
                if (amount == null || amount <= 0) { setD(() => errorMessage = 'Please enter a valid amount.'); return; }

                final item = RecurringExpense(
                  id: const Uuid().v4(),
                  name: name,
                  amount: amount,
                  category: selectedCategory ?? 'Uncategorized',
                  frequency: frequency,
                  nextDueDate: DateTime.now(),
                  description: descController.text.trim(),
                );
                await HiveService.addRecurringExpense(item);
                if (mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditDialog(RecurringExpense currentItem) async {
    final nameController = TextEditingController(text: currentItem.name);
    final amountController = TextEditingController(text: currentItem.amount.toString());
    final descController = TextEditingController(text: currentItem.description);
    String? selectedCategory = currentItem.category;
    String frequency = currentItem.frequency;
    String? errorMessage;

    final budgets = HiveService.getAllBudgets();
    List<String> availableCategories = budgets.map((b) => b.name).toList();
    if (!availableCategories.contains(selectedCategory)) {
      availableCategories.add(selectedCategory);
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Edit Recurring Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(errorMessage!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description (Optional)'),
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: 'Amount', prefixText: CurrencyUtils.symbol),
                ),
                const SizedBox(height: 12),
                const Text('Category', style: TextStyle(fontSize: 13, color: Colors.grey)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: selectedCategory,
                  items: availableCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setD(() => selectedCategory = v!),
                ),
                const SizedBox(height: 12),
                const Text('Frequency', style: TextStyle(fontSize: 13, color: Colors.grey)),
                DropdownButton<String>(
                  isExpanded: true,
                  value: frequency,
                  items: const [
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                  ],
                  onChanged: (v) => setD(() => frequency = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameController.text.trim();
                final amount = double.tryParse(amountController.text.trim());
                if (name.isEmpty) { setD(() => errorMessage = 'Please enter a name.'); return; }
                if (amount == null || amount <= 0) { setD(() => errorMessage = 'Please enter a valid amount.'); return; }

                final updatedItem = currentItem.copyWith(
                  name: name,
                  amount: amount,
                  category: selectedCategory,
                  frequency: frequency,
                  description: descController.text.trim(),
                );
                await HiveService.updateRecurringExpense(updatedItem);
                if (mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: StreamBuilder<dynamic>(
          stream: HiveService.watchRecurring(),
          builder: (context, _) {
            final items = HiveService.getAllRecurringExpenses();
            return SingleChildScrollView(
              padding: const EdgeInsets.only(left: 16, right: 16, top: 24, bottom: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recurring',
                        style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white),
                      ),
                      IconButton(
                        onPressed: _showAddDialog,
                        icon: const Icon(Icons.add_circle, color: Colors.white, size: 32),
                        tooltip: 'Add recurring expense',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Auto-added on each due date',
                    style: TextStyle(fontSize: 14, color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  if (items.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: const Center(
                        child: Column(
                          children: [
                            Icon(Icons.repeat, size: 48, color: Color(0xFF667eea)),
                            SizedBox(height: 12),
                            Text('No recurring expenses yet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF333333))),
                            SizedBox(height: 4),
                            Text('Tap + to add subscriptions or bills', style: TextStyle(fontSize: 13, color: Color(0xFF666666))),
                          ],
                        ),
                      ),
                    )
                  else
                    ...items.map((item) {
                      final catColor = CategoryUtils.getCategoryColor(item.category);
                      final catIcon = CategoryUtils.getCategoryIcon(item.category);
                      final due = item.nextDueDate;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 2))],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(color: catColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                child: Icon(catIcon, color: catColor, size: 24),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF333333))),
                                    if (item.description.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        item.description,
                                        style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                                      ),
                                    ],
                                    const SizedBox(height: 4),
                                    Text(
                                      '${item.category} · ${item.frequency == 'weekly' ? 'Weekly' : item.frequency == 'monthly' ? 'Monthly' : 'Yearly'}',
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF666666)),
                                    ),
                                    Text(
                                      'Next: ${_monthNames[due.month]} ${due.day}, ${due.year}',
                                      style: TextStyle(fontSize: 12, color: catColor, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                CurrencyUtils.format(item.amount),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFef4444)),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF6C63FF), size: 20),
                                    onPressed: () => _showEditDialog(item),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Color(0xFFef4444), size: 20),
                                    onPressed: () async {
                                      await HiveService.deleteRecurringExpense(item.id);
                                    },
                                  ),
                                ],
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
        ),
      ),
    );
  }
}
