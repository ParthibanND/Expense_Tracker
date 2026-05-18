import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../services/hive_service.dart';
import '../models/expense.dart';
import '../utils/category_utils.dart';

class AddExpensePage extends StatefulWidget {
  /// Optional pre-filled expense from an SMS-detected notification.
  final Expense? prefill;

  const AddExpensePage({super.key, this.prefill});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  String? _selectedCategory;
  bool _isSubmitting = false;
  String? _successMessage;
  String? _errorMessage;
  bool _isPrefilled = false;

  @override
  void initState() {
    super.initState();
    if (widget.prefill != null) {
      _isPrefilled = true;
      _amountController.text = widget.prefill!.amount.toStringAsFixed(2);
      _descriptionController.text = widget.prefill!.note;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _saveExpense() async {
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText);

    if (amountText.isEmpty || amount == null || amount <= 0) {
      setState(() {
        _errorMessage = 'Enter a valid amount.';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // Create and save expense
      final actualCategory = _selectedCategory ?? 'Other';

      // Duplicate detection
      final recentExpenses = HiveService.getRecentExpenses(5);
      final isDuplicate = recentExpenses.any((e) => 
          e.amount == amount && 
          e.category == actualCategory && 
          DateTime.now().difference(e.date).inSeconds < 60);

      if (isDuplicate) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Duplicate transaction detected.';
            _isSubmitting = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Duplicate transaction detected (same amount & category within 60s).')),
          );
        }
        return;
      }

      final newExpense = Expense(
        id: widget.prefill?.id ?? const Uuid().v4(),
        amount: amount,
        category: actualCategory,
        note: _descriptionController.text.trim().isEmpty
            ? actualCategory
            : _descriptionController.text.trim(),
        date: DateTime.now(),
        paymentMethod: 'Card',
      );

      await HiveService.addExpense(newExpense);

      // If this was a pending (SMS-detected) expense, remove from inbox
      if (widget.prefill != null) {
        await HiveService.deletePendingExpense(widget.prefill!.id);
      }

      setState(() {
        _successMessage = 'Expense saved successfully!';
      });

      // Clear form after 2 seconds
      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        setState(() {
          _amountController.clear();
          _descriptionController.clear();
          _selectedCategory = null;
        });

        // Clear success message after another 2 seconds
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          setState(() {
            _successMessage = null;
          });
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to save expense: $e';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save expense: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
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
                children: [
                  if (widget.prefill != null)
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  Text(
                    widget.prefill != null
                        ? 'Confirm Expense'
                        : 'Add Expense',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              if (widget.prefill != null)
                Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 4),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.sms, color: Colors.white70, size: 16),
                      const SizedBox(width: 8),
                      const Text(
                        'Auto-detected from SMS',
                        style:
                            TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              if (_successMessage != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10b981),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _successMessage!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFef4444),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              // Amount Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Amount',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            '₹',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF667eea),
                            ),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF333333),
                            ),
                            decoration: const InputDecoration(
                              hintText: '0.00',
                              hintStyle: TextStyle(color: Color(0xFFcccccc)),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                            // Lock amount field when pre-filled from SMS
                            enabled: !_isSubmitting && !_isPrefilled,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              // Category Section - reactive to budget changes
              StreamBuilder<dynamic>(
                stream: HiveService.watchBudgets(),
                builder: (context, _) {
                  final budgets = HiveService.getAllBudgets();
                  if (budgets.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No budget categories available. Please add some in the Budget tab first.',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  }

                  // Reset selected category if it no longer exists
                  if (_selectedCategory == null || !budgets.any((b) => b.name == _selectedCategory)) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        setState(() {
                          _selectedCategory = budgets.first.name;
                        });
                      }
                    });
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Category',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: budgets.map((budget) {
                          final categoryName = budget.name;
                          final isSelected = _selectedCategory == categoryName;
                          final catColor = CategoryUtils.getCategoryColor(categoryName);
                          final catIcon = CategoryUtils.getCategoryIcon(categoryName);

                          return GestureDetector(
                            onTap: _isSubmitting
                                ? null
                                : () {
                                    setState(() {
                                      _selectedCategory = categoryName;
                                    });
                                  },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? catColor : Colors.transparent,
                                  width: 2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(
                                      isSelected ? 0.12 : 0.08,
                                    ),
                                    blurRadius: isSelected ? 12 : 8,
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    catIcon,
                                    size: 28,
                                    color: isSelected ? catColor : const Color(0xFF333333),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    categoryName,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                      color: isSelected ? catColor : const Color(0xFF333333),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              // Description Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Description (Optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    decoration: InputDecoration(
                      hintText: 'Add notes...',
                      hintStyle: const TextStyle(color: Color(0xFFcccccc)),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: 3,
                    enabled: !_isSubmitting,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _saveExpense,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.white,
                    disabledBackgroundColor: Colors.white.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    _isSubmitting ? 'Adding...' : 'Add Expense',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF667eea),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
