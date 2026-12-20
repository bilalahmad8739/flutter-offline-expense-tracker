import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/connectivity_service.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/sync_result.dart';
import '../../domain/repositories/expense_repository.dart';

/// Presentation state for the expenses feature (Provider / ChangeNotifier).
///
/// The UI only reads getters and calls methods here; it never talks to
/// the repository, Hive or the network directly.
class ExpenseProvider extends ChangeNotifier {
  ExpenseProvider({
    required ExpenseRepository repository,
    required ConnectivityService connectivity,
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  })  : _repository = repository,
        _connectivity = connectivity,
        _uuid = uuid,
        _now = clock ?? DateTime.now {
    final now = _now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  final ExpenseRepository _repository;
  final ConnectivityService _connectivity;
  final Uuid _uuid;
  final DateTime Function() _now;
  StreamSubscription<bool>? _connectivitySub;
  bool _disposed = false;

  List<Expense> _expenses = [];
  late DateTime _selectedMonth;
  ExpenseCategory? _categoryFilter;
  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isOnline = true;
  int _pendingCount = 0;
  SyncResult? _lastSync;
  String? _errorMessage;

  // ---------- Getters used by the UI ----------

  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isOnline => _isOnline;
  int get pendingCount => _pendingCount;
  SyncResult? get lastSync => _lastSync;
  String? get errorMessage => _errorMessage;
  DateTime get selectedMonth => _selectedMonth;
  ExpenseCategory? get categoryFilter => _categoryFilter;

  /// Expenses in the selected month (before the category filter).
  List<Expense> get monthExpenses => _expenses
      .where((e) =>
          e.date.year == _selectedMonth.year &&
          e.date.month == _selectedMonth.month)
      .toList();

  /// What the list shows: selected month + optional category.
  List<Expense> get visibleExpenses => _categoryFilter == null
      ? monthExpenses
      : monthExpenses.where((e) => e.category == _categoryFilter).toList();

  double get monthTotal =>
      monthExpenses.fold<double>(0, (sum, e) => sum + e.amount);

  /// Category totals for the selected month, biggest first.
  Map<ExpenseCategory, double> get totalsByCategory {
    final totals = <ExpenseCategory, double>{};
    for (final e in monthExpenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted);
  }

  // ---------- Lifecycle ----------

  Future<void> init() async {
    _isOnline = await _connectivity.isOnline;
    _connectivitySub = _connectivity.onStatusChange.listen((online) {
      _isOnline = online;
      _notify();
      if (online) sync();
    });
    await load();
    if (_isOnline) await sync();
  }

  Future<void> load() async {
    _isLoading = true;
    _notify();
    await _refresh();
    _isLoading = false;
    _notify();
  }

  // ---------- Actions ----------

  Future<void> addExpense({
    required String title,
    required double amount,
    required ExpenseCategory category,
    required DateTime date,
  }) {
    return _saveAndSync(Expense(
      id: _uuid.v4(),
      title: title.trim(),
      amount: amount,
      category: category,
      date: date,
      updatedAt: _now().toUtc(),
    ));
  }

  Future<void> updateExpense(Expense expense) => _saveAndSync(expense);

  Future<void> deleteExpense(String id) async {
    // Remove from the list right away so a swiped tile disappears instantly.
    _expenses = _expenses.where((e) => e.id != id).toList();
    _notify();
    await _repository.deleteExpense(id);
    await _refresh();
    _notify();
    if (_isOnline) unawaited(sync());
  }

  Future<void> sync() async {
    if (_isSyncing || !_isOnline) return;
    _isSyncing = true;
    _errorMessage = null;
    _notify();
    try {
      _lastSync = await _repository.sync();
      if (_lastSync!.hasFailures) {
        _errorMessage =
            '${_lastSync!.failed} change(s) could not sync. Will retry.';
      }
    } catch (_) {
      _errorMessage = 'Sync failed. Your data is safe on this device.';
    } finally {
      _isSyncing = false;
      await _refresh();
      _notify();
    }
  }

  void changeMonth(int delta) {
    _selectedMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    _notify();
  }

  void setCategoryFilter(ExpenseCategory? category) {
    _categoryFilter = category;
    _notify();
  }

  void clearError() {
    _errorMessage = null;
    _notify();
  }

  // ---------- Internals ----------

  Future<void> _saveAndSync(Expense expense) async {
    await _repository.saveExpense(expense);
    await _refresh();
    _notify();
    if (_isOnline) unawaited(sync());
  }

  Future<void> _refresh() async {
    _expenses = await _repository.getExpenses();
    _pendingCount = await _repository.pendingChanges();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySub?.cancel();
    super.dispose();
  }
}
