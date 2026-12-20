import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:offline_expense_tracker/core/error/exceptions.dart';
import 'package:offline_expense_tracker/core/network/connectivity_service.dart';
import 'package:offline_expense_tracker/features/expenses/data/datasources/expense_local_data_source.dart';
import 'package:offline_expense_tracker/features/expenses/data/datasources/expense_remote_data_source.dart';
import 'package:offline_expense_tracker/features/expenses/data/models/expense_model.dart';
import 'package:offline_expense_tracker/features/expenses/data/repositories/expense_repository_impl.dart';
import 'package:offline_expense_tracker/features/expenses/domain/entities/expense.dart';
import 'package:offline_expense_tracker/features/expenses/domain/entities/sync_result.dart';

class MockRemote extends Mock implements ExpenseRemoteDataSource {}

class MockConnectivity extends Mock implements ConnectivityService {}

/// Simple in-memory stand-in for Hive.
class FakeLocal implements ExpenseLocalDataSource {
  final Map<String, ExpenseModel> items = {};
  DateTime? lastSynced;

  @override
  Future<List<ExpenseModel>> getAll() async => items.values.toList();

  @override
  Future<void> put(ExpenseModel expense) async => items[expense.id] = expense;

  @override
  Future<void> remove(String id) async => items.remove(id);

  @override
  Future<DateTime?> getLastSyncedAt() async => lastSynced;

  @override
  Future<void> setLastSyncedAt(DateTime time) async => lastSynced = time;
}

void main() {
  late FakeLocal local;
  late MockRemote remote;
  late MockConnectivity connectivity;
  late ExpenseRepositoryImpl repository;
  final now = DateTime.utc(2026, 12, 20, 12);

  Expense expense(String id, {DateTime? updatedAt}) => Expense(
        id: id,
        title: 'Item $id',
        amount: 100,
        category: ExpenseCategory.food,
        date: DateTime(2026, 12, 20),
        updatedAt: updatedAt ?? now,
      );

  setUpAll(() {
    registerFallbackValue(ExpenseModel.fromEntity(expense('fallback')));
  });

  setUp(() {
    local = FakeLocal();
    remote = MockRemote();
    connectivity = MockConnectivity();
    repository = ExpenseRepositoryImpl(
      local: local,
      remote: remote,
      connectivity: connectivity,
      clock: () => now,
    );
    when(() => connectivity.isOnline).thenAnswer((_) async => true);
    when(() => remote.upsert(any())).thenAnswer((_) async {});
    when(() => remote.fetchChangedSince(any())).thenAnswer((_) async => []);
  });

  test('saving works offline and is queued as pending', () async {
    await repository.saveExpense(expense('a'));

    expect(local.items['a']!.isPending, isTrue);
    expect(await repository.pendingChanges(), 1);
    expect(await repository.getExpenses(), hasLength(1));
  });

  test('delete hides the item but keeps a tombstone until synced', () async {
    await repository.saveExpense(expense('a'));
    await repository.deleteExpense('a');

    expect(await repository.getExpenses(), isEmpty);
    expect(local.items['a']!.isDeleted, isTrue);
  });

  test('sync does nothing when offline', () async {
    when(() => connectivity.isOnline).thenAnswer((_) async => false);
    await repository.saveExpense(expense('a'));

    final result = await repository.sync();

    expect(result, const SyncResult.offline());
    verifyNever(() => remote.upsert(any()));
    expect(await repository.pendingChanges(), 1);
  });

  test('sync pushes pending items and marks them synced', () async {
    await repository.saveExpense(expense('a'));

    final result = await repository.sync();

    expect(result.pushed, 1);
    expect(local.items['a']!.syncStatus, SyncStatus.synced);
    expect(await repository.pendingChanges(), 0);
  });

  test('synced tombstones are removed from the device', () async {
    await repository.saveExpense(expense('a'));
    await repository.deleteExpense('a');

    await repository.sync();

    expect(local.items.containsKey('a'), isFalse);
  });

  test('a failed push stays queued for the next sync', () async {
    when(() => remote.upsert(any())).thenThrow(const ServerException('down'));
    await repository.saveExpense(expense('a'));

    final result = await repository.sync();

    expect(result.failed, 1);
    expect(local.items['a']!.isPending, isTrue);
  });

  test('newer server changes win, older ones are ignored', () async {
    await local.put(ExpenseModel.fromEntity(
      expense('a', updatedAt: now),
      syncStatus: SyncStatus.synced,
    ));
    await local.put(ExpenseModel.fromEntity(
      expense('b', updatedAt: now),
      syncStatus: SyncStatus.synced,
    ));
    final newer = ExpenseModel.fromEntity(
      expense('a', updatedAt: now.add(const Duration(hours: 1)))
          .copyWith(title: 'From server'),
      syncStatus: SyncStatus.synced,
    );
    final older = ExpenseModel.fromEntity(
      expense('b', updatedAt: now.subtract(const Duration(hours: 1)))
          .copyWith(title: 'Old server copy'),
      syncStatus: SyncStatus.synced,
    );
    when(() => remote.fetchChangedSince(any()))
        .thenAnswer((_) async => [newer, older]);

    final result = await repository.sync();

    expect(result.pulled, 1);
    expect(local.items['a']!.title, 'From server');
    expect(local.items['b']!.title, 'Item b');
    expect(local.lastSynced, now);
  });

  test('a delete from the server removes the local copy', () async {
    await local.put(ExpenseModel.fromEntity(
      expense('a', updatedAt: now),
      syncStatus: SyncStatus.synced,
    ));
    final deleted = ExpenseModel.fromEntity(
      expense('a', updatedAt: now.add(const Duration(minutes: 5))),
      syncStatus: SyncStatus.synced,
      isDeleted: true,
    );
    when(() => remote.fetchChangedSince(any()))
        .thenAnswer((_) async => [deleted]);

    await repository.sync();

    expect(local.items.containsKey('a'), isFalse);
  });
}
