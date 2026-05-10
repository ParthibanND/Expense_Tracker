import 'package:hive/hive.dart';

part 'user.g.dart';

@HiveType(typeId: 2)
class User {
  @HiveField(0)
  final String name;

  @HiveField(1)
  final String email;

  @HiveField(2)
  final String phone;

  const User({
    required this.name,
    required this.email,
    required this.phone,
  });

  // Copy with method for easy updates
  User copyWith({
    String? name,
    String? email,
    String? phone,
  }) {
    return User(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }
}
