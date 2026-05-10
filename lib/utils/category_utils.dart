import 'package:flutter/material.dart';

class CategoryUtils {
  static IconData getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return Icons.fastfood;
      case 'travel':
        return Icons.local_taxi;
      case 'shopping':
        return Icons.shopping_bag;
      case 'bills':
        return Icons.receipt_long;
      case 'entertainment':
        return Icons.movie;
      case 'healthcare':
      case 'health':
      case 'medical':
        return Icons.medical_services;
      case 'education':
        return Icons.school;
      case 'salary':
      case 'income':
        return Icons.attach_money;
      case 'grocery':
      case 'groceries':
        return Icons.local_grocery_store;
      case 'uncategorized':
      case 'untracked':
        return Icons.help_outline;
      default:
        return Icons.category;
    }
  }

  static Color getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'food':
        return const Color(0xFFFF6B6B);
      case 'travel':
        return const Color(0xFF4ECDC4);
      case 'shopping':
        return const Color(0xFF95E1D3);
      case 'bills':
        return const Color(0xFFA78BFA);
      case 'entertainment':
        return const Color(0xFFFFB26B);
      case 'healthcare':
      case 'health':
      case 'medical':
        return const Color(0xFFF06292);
      case 'education':
        return const Color(0xFF4DB6AC);
      case 'salary':
      case 'income':
        return const Color(0xFF81C784);
      case 'grocery':
      case 'groceries':
        return const Color(0xFFBA68C8);
      case 'uncategorized':
      case 'untracked':
        return const Color(0xFF9E9E9E);
      default:
        // Hash the string to generate a consistent color
        int hash = category.hashCode;
        int r = (hash & 0xFF0000) >> 16;
        int g = (hash & 0x00FF00) >> 8;
        int b = hash & 0x0000FF;
        
        // Ensure colors aren't too bright or dark
        r = (r % 128) + 64;
        g = (g % 128) + 64;
        b = (b % 128) + 64;
        
        return Color.fromRGBO(r, g, b, 1.0);
    }
  }
}
