import 'package:equatable/equatable.dart';

enum ExpenseCategory { food, transport, shopping, bills, health, entertainment, other }

/// Pure business object. Knows nothing about Hive, JSON or sync.
class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final double amount;
  final ExpenseCategory category;

  /// The day the money was spent.
  final DateTime date;

  /// Last time this record changed. Used to resolve sync conflicts.
  final DateTime updatedAt;

  Expense copyWith({
    String? title,
    double? amount,
    ExpenseCategory? category,
    DateTime? date,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, title, amount, category, date, updatedAt];
}
