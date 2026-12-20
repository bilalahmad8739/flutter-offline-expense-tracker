import 'package:flutter_test/flutter_test.dart';
import 'package:offline_expense_tracker/features/expenses/data/models/expense_model.dart';
import 'package:offline_expense_tracker/features/expenses/domain/entities/expense.dart';

void main() {
  final model = ExpenseModel(
    id: '1',
    title: 'Lunch',
    amount: 450,
    category: ExpenseCategory.food,
    date: DateTime(2026, 12, 20),
    updatedAt: DateTime.utc(2026, 12, 20, 10),
  );

  test('survives a round trip through the local map', () {
    expect(ExpenseModel.fromMap(model.toMap()), model);
  });

  test('keeps the sync status and tombstone flag', () {
    final deletedSynced = ExpenseModel.fromEntity(
      model,
      syncStatus: SyncStatus.synced,
      isDeleted: true,
    );

    final restored = ExpenseModel.fromMap(deletedSynced.toMap());

    expect(restored.syncStatus, SyncStatus.synced);
    expect(restored.isDeleted, isTrue);
  });

  test('remote map has no local sync status', () {
    expect(model.toRemoteMap().containsKey('sync_status'), isFalse);
  });

  test('unknown category falls back to other', () {
    final map = model.toMap()..['category'] = 'space_travel';
    expect(ExpenseModel.fromMap(map).category, ExpenseCategory.other);
  });
}
