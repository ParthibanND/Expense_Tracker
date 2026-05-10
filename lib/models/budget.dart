import 'package:hive/hive.dart';

part 'budget.g.dart';

@HiveType(typeId: 1)
class Budget {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double limit;

  @HiveField(3)
  final DateTime createdDate;

  @HiveField(4, defaultValue: false)
  final bool rollover;

  Budget({
    required this.id,
    required this.name,
    required this.limit,
    required this.createdDate,
    this.rollover = false,
  });

  // Copy with method for easy updates
  Budget copyWith({
    String? id,
    String? name,
    double? limit,
    DateTime? createdDate,
    bool? rollover,
  }) {
    return Budget(
      id: id ?? this.id,
      name: name ?? this.name,
      limit: limit ?? this.limit,
      createdDate: createdDate ?? this.createdDate,
      rollover: rollover ?? this.rollover,
    );
  }
}
