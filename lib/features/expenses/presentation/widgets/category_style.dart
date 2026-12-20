import 'package:flutter/material.dart';

import '../../domain/entities/expense.dart';

/// Keeps icons and colors out of the domain layer.
extension CategoryStyle on ExpenseCategory {
  String get label => switch (this) {
        ExpenseCategory.food => 'Food',
        ExpenseCategory.transport => 'Transport',
        ExpenseCategory.shopping => 'Shopping',
        ExpenseCategory.bills => 'Bills',
        ExpenseCategory.health => 'Health',
        ExpenseCategory.entertainment => 'Entertainment',
        ExpenseCategory.other => 'Other',
      };

  IconData get icon => switch (this) {
        ExpenseCategory.food => Icons.restaurant,
        ExpenseCategory.transport => Icons.directions_bus,
        ExpenseCategory.shopping => Icons.shopping_bag,
        ExpenseCategory.bills => Icons.receipt_long,
        ExpenseCategory.health => Icons.medical_services,
        ExpenseCategory.entertainment => Icons.movie,
        ExpenseCategory.other => Icons.category,
      };

  Color get color => switch (this) {
        ExpenseCategory.food => Colors.orange,
        ExpenseCategory.transport => Colors.blue,
        ExpenseCategory.shopping => Colors.pink,
        ExpenseCategory.bills => Colors.teal,
        ExpenseCategory.health => Colors.red,
        ExpenseCategory.entertainment => Colors.purple,
        ExpenseCategory.other => Colors.blueGrey,
      };
}
