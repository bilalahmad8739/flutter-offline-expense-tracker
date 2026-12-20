import '../../../../core/network/connectivity_service.dart';
import '../../domain/entities/expense.dart';
import '../../domain/entities/sync_result.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/expense_local_data_source.dart';
import '../datasources/expense_remote_data_source.dart';
import '../models/expense_model.dart';

/// Offline-first repository.
///
/// * Writes always go to Hive first and are marked `pending`.
/// * [sync] pushes pending changes, then pulls server changes.
/// * Conflicts use "last write wins" on `updatedAt`.
class ExpenseRepositoryImpl implements ExpenseRepository {
  ExpenseRepositoryImpl({
    required ExpenseLocalDataSource local,
    required ExpenseRemoteDataSource remote,
    required ConnectivityService connectivity,
    DateTime Function()? clock,
  })  : _local = local,
        _remote = remote,
        _connectivity = connectivity,
        _now = clock ?? DateTime.now;

  final ExpenseLocalDataSource _local;
  final ExpenseRemoteDataSource _remote;
  final ConnectivityService _connectivity;
  final DateTime Function() _now;

  @override
  Future<List<Expense>> getExpenses() async {
    final all = await _local.getAll();
    final visible = all.where((e) => !e.isDeleted).map((e) => e.toEntity()).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return visible;
  }

  @override
  Future<void> saveExpense(Expense expense) => _local.put(
        ExpenseModel.fromEntity(expense.copyWith(updatedAt: _now().toUtc())),
      );

  @override
  Future<void> deleteExpense(String id) async {
    final all = await _local.getAll();
    final matches = all.where((e) => e.id == id);
    if (matches.isEmpty) return;
    await _local.put(
      ExpenseModel.fromEntity(
        matches.first.copyWith(updatedAt: _now().toUtc()),
        isDeleted: true,
      ),
    );
  }

  @override
  Future<int> pendingChanges() async =>
      (await _local.getAll()).where((e) => e.isPending).length;

  @override
  Future<SyncResult> sync() async {
    if (!await _connectivity.isOnline) return const SyncResult.offline();

    final (pushed, failed) = await _push();
    final pulled = await _pull();
    return SyncResult(pushed: pushed, pulled: pulled, failed: failed);
  }

  /// Sends every pending change. A failed item stays queued for next time.
  Future<(int, int)> _push() async {
    var pushed = 0;
    var failed = 0;
    final pending = (await _local.getAll()).where((e) => e.isPending);

    for (final item in pending) {
      try {
        await _remote.upsert(item);
        if (item.isDeleted) {
          await _local.remove(item.id);
        } else {
          await _local.put(item.withStatus(SyncStatus.synced));
        }
        pushed++;
      } catch (_) {
        failed++;
      }
    }
    return (pushed, failed);
  }

  /// Saves server changes that are newer than what this device has.
  Future<int> _pull() async {
    final startedAt = _now().toUtc();
    final since = await _local.getLastSyncedAt();
    final remoteChanges = await _remote.fetchChangedSince(since);
    final localById = {for (final e in await _local.getAll()) e.id: e};

    var pulled = 0;
    for (final remote in remoteChanges) {
      final local = localById[remote.id];
      final remoteIsNewer =
          local == null || remote.updatedAt.isAfter(local.updatedAt);
      if (!remoteIsNewer) continue;

      if (remote.isDeleted) {
        if (local != null) {
          await _local.remove(remote.id);
          pulled++;
        }
      } else {
        await _local.put(remote.withStatus(SyncStatus.synced));
        pulled++;
      }
    }

    await _local.setLastSyncedAt(startedAt);
    return pulled;
  }
}
