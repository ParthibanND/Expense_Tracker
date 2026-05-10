import '../services/hive_service.dart';

class CurrencyUtils {
  static const List<Map<String, String>> supportedCurrencies = [
    {'symbol': '₹', 'name': 'Indian Rupee (INR)', 'code': 'INR'},
    {'symbol': '\$', 'name': 'US Dollar (USD)', 'code': 'USD'},
    {'symbol': '€', 'name': 'Euro (EUR)', 'code': 'EUR'},
    {'symbol': '£', 'name': 'British Pound (GBP)', 'code': 'GBP'},
    {'symbol': '¥', 'name': 'Japanese Yen (JPY)', 'code': 'JPY'},
    {'symbol': '¥', 'name': 'Chinese Yuan (CNY)', 'code': 'CNY'},
    {'symbol': '₩', 'name': 'South Korean Won (KRW)', 'code': 'KRW'},
    {'symbol': 'A\$', 'name': 'Australian Dollar (AUD)', 'code': 'AUD'},
    {'symbol': 'C\$', 'name': 'Canadian Dollar (CAD)', 'code': 'CAD'},
    {'symbol': 'CHF', 'name': 'Swiss Franc (CHF)', 'code': 'CHF'},
  ];

  /// Returns the current currency symbol from settings (default ₹)
  static String get symbol {
    return HiveService.getSetting<String>('currencySymbol', defaultValue: '₹');
  }

  /// Formats an amount with the current currency symbol
  static String format(double amount, {int decimals = 0}) {
    return '$symbol${amount.toStringAsFixed(decimals)}';
  }

  /// Formats with 2 decimal places
  static String formatDetailed(double amount) {
    return '$symbol${amount.toStringAsFixed(2)}';
  }
}
