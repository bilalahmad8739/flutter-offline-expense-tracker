import '../entities/expense.dart';
import '../entities/sync_result.dart';

/// Offline-first contract: every write goes to the device first,
/// and [sync] exchanges changes with the server when there is internet.
abstract class ExpenseRepository {
  Future<List<Expense>> getExpenses();

  /// Creates the expense, or updates it if the id already exists.
  Future<void> saveExpense(Expense expense);

  Future<void> deleteExpense(String id);

  /// Number of local changes waiting to be synced.
  Future<int> pendingChanges();

  Future<SyncResult> sync();
}
