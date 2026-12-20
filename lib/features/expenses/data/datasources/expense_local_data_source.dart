import 'package:hive/hive.dart';

import '../models/expense_model.dart';

/// The source of truth for the UI. Everything is read from and written here first.
abstract class ExpenseLocalDataSource {
  /// All records, including deletes that haven't reached the server yet.
  Future<List<ExpenseModel>> getAll();

  Future<void> put(ExpenseModel expense);

  /// Removes the record from the device completely.
  Future<void> remove(String id);

  Future<DateTime?> getLastSyncedAt();

  Future<void> setLastSyncedAt(DateTime time);
}

class HiveExpenseLocalDataSource implements ExpenseLocalDataSource {
  const HiveExpenseLocalDataSource(this._expenses, this._meta);

  static const expensesBoxName = 'expenses';
  static const metaBoxName = 'sync_meta';
  static const _lastSyncedKey = 'last_synced_at';

  final Box<dynamic> _expenses;
  final Box<dynamic> _meta;

  @override
  Future<List<ExpenseModel>> getAll() async => _expenses.values
      .map((v) => ExpenseModel.fromMap(Map<String, dynamic>.from(v as Map)))
      .toList();

  @override
  Future<void> put(ExpenseModel expense) =>
      _expenses.put(expense.id, expense.toMap());

  @override
  Future<void> remove(String id) => _expenses.delete(id);

  @override
  Future<DateTime?> getLastSyncedAt() async {
    final value = _meta.get(_lastSyncedKey) as String?;
    return value == null ? null : DateTime.parse(value);
  }

  @override
  Future<void> setLastSyncedAt(DateTime time) =>
      _meta.put(_lastSyncedKey, time.toUtc().toIso8601String());
}
