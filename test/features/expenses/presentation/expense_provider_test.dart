import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:offline_expense_tracker/core/network/connectivity_service.dart';
import 'package:offline_expense_tracker/features/expenses/domain/entities/expense.dart';
import 'package:offline_expense_tracker/features/expenses/domain/entities/sync_result.dart';
import 'package:offline_expense_tracker/features/expenses/domain/repositories/expense_repository.dart';
import 'package:offline_expense_tracker/features/expenses/presentation/providers/expense_provider.dart';

class MockRepository extends Mock implements ExpenseRepository {}

class MockConnectivity extends Mock implements ConnectivityService {}

void main() {
  late MockRepository repository;
  late MockConnectivity connectivity;
  late StreamController<bool> connectivityChanges;
  late ExpenseProvider provider;

  final today = DateTime(2026, 12, 20);

  Expense expense(
    String id,
    double amount,
    ExpenseCategory category, {
    DateTime? date,
  }) =>
      Expense(
        id: id,
        title: id,
        amount: amount,
        category: category,
        date: date ?? today,
        updatedAt: today,
      );

  setUpAll(() => registerFallbackValue(expense('x', 1, ExpenseCategory.other)));

  setUp(() {
    repository = MockRepository();
    connectivity = MockConnectivity();
    connectivityChanges = StreamController<bool>.broadcast();

    when(() => connectivity.isOnline).thenAnswer((_) async => false);
    when(() => connectivity.onStatusChange)
        .thenAnswer((_) => connectivityChanges.stream);
    when(() => repository.pendingChanges()).thenAnswer((_) async => 0);
    when(() => repository.sync())
        .thenAnswer((_) async => const SyncResult(pushed: 1));
    when(() => repository.saveExpense(any())).thenAnswer((_) async {});
    when(() => repository.deleteExpense(any())).thenAnswer((_) async {});
    when(() => repository.getExpenses()).thenAnswer((_) async => [
          expense('lunch', 500, ExpenseCategory.food),
          expense('bus', 100, ExpenseCategory.transport),
          expense('dinner', 700, ExpenseCategory.food),
          expense('last month', 999, ExpenseCategory.bills,
              date: DateTime(2026, 11, 5)),
        ]);

    provider = ExpenseProvider(
      repository: repository,
      connectivity: connectivity,
      clock: () => today,
    );
  });

  tearDown(() async {
    provider.dispose();
    await connectivityChanges.close();
  });

  test('only counts the selected month', () async {
    await provider.init();

    expect(provider.monthExpenses, hasLength(3));
    expect(provider.monthTotal, 1300);
  });

  test('groups totals by category, biggest first', () async {
    await provider.init();

    final totals = provider.totalsByCategory;
    expect(totals.keys.first, ExpenseCategory.food);
    expect(totals[ExpenseCategory.food], 1200);
    expect(totals[ExpenseCategory.transport], 100);
  });

  test('category filter narrows the visible list', () async {
    await provider.init();

    provider.setCategoryFilter(ExpenseCategory.transport);

    expect(provider.visibleExpenses.single.id, 'bus');
  });

  test('changing month shows that month', () async {
    await provider.init();

    provider.changeMonth(-1);

    expect(provider.monthTotal, 999);
  });

  test('adding offline saves locally without syncing', () async {
    await provider.init();

    await provider.addExpense(
      title: '  Tea  ',
      amount: 50,
      category: ExpenseCategory.food,
      date: today,
    );

    final saved =
        verify(() => repository.saveExpense(captureAny())).captured.single
            as Expense;
    expect(saved.title, 'Tea');
    verifyNever(() => repository.sync());
  });

  test('coming back online triggers a sync', () async {
    await provider.init();

    connectivityChanges.add(true);
    await Future<void>.delayed(Duration.zero);

    expect(provider.isOnline, isTrue);
    verify(() => repository.sync()).called(1);
  });

  test('a failing sync shows an error but keeps the data', () async {
    when(() => connectivity.isOnline).thenAnswer((_) async => true);
    when(() => repository.sync()).thenThrow(Exception('boom'));

    await provider.init();

    expect(provider.errorMessage, isNotNull);
    expect(provider.monthExpenses, hasLength(3));
  });
}
