import 'package:hive/hive.dart';

part 'recurring_expense.g.dart';

@HiveType(typeId: 3)
class RecurringExpense {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double amount;

  @HiveField(3)
  final String category;

  @HiveField(4)
  final String frequency; // 'monthly' | 'weekly' | 'yearly'

  @HiveField(5)
  final DateTime nextDueDate;

  @HiveField(6)
  final bool isActive;

  @HiveField(7, defaultValue: '')
  final String description;

  RecurringExpense({
    required this.id,
    required this.name,
    required this.amount,
    required this.category,
    required this.frequency,
    required this.nextDueDate,
    this.isActive = true,
    this.description = '',
  });

  RecurringExpense copyWith({
    String? id,
    String? name,
    double? amount,
    String? category,
    String? frequency,
    DateTime? nextDueDate,
    bool? isActive,
    String? description,
  }) {
    return RecurringExpense(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      nextDueDate: nextDueDate ?? this.nextDueDate,
      isActive: isActive ?? this.isActive,
      description: description ?? this.description,
    );
  }
}
