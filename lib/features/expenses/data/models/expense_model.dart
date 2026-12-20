import '../../domain/entities/expense.dart';

enum SyncStatus { synced, pending }

/// Data-layer version of [Expense] that also tracks sync state.
///
/// Deletes are stored as tombstones ([isDeleted] = true) until the server
/// has received them, so a delete made offline is not lost.
class ExpenseModel extends Expense {
  const ExpenseModel({
    required super.id,
    required super.title,
    required super.amount,
    required super.category,
    required super.date,
    required super.updatedAt,
    this.syncStatus = SyncStatus.pending,
    this.isDeleted = false,
  });

  factory ExpenseModel.fromEntity(
    Expense expense, {
    SyncStatus syncStatus = SyncStatus.pending,
    bool isDeleted = false,
  }) {
    return ExpenseModel(
      id: expense.id,
      title: expense.title,
      amount: expense.amount,
      category: expense.category,
      date: expense.date,
      updatedAt: expense.updatedAt,
      syncStatus: syncStatus,
      isDeleted: isDeleted,
    );
  }

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as String,
      title: map['title'] as String,
      amount: (map['amount'] as num).toDouble(),
      category: ExpenseCategory.values.firstWhere(
        (c) => c.name == map['category'],
        orElse: () => ExpenseCategory.other,
      ),
      date: DateTime.parse(map['date'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      syncStatus: map['sync_status'] == SyncStatus.synced.name
          ? SyncStatus.synced
          : SyncStatus.pending,
      isDeleted: map['deleted'] as bool? ?? false,
    );
  }

  final SyncStatus syncStatus;
  final bool isDeleted;

  bool get isPending => syncStatus == SyncStatus.pending;

  /// Map stored in Hive (includes the local sync status).
  Map<String, dynamic> toMap() => {
        ...toRemoteMap(),
        'sync_status': syncStatus.name,
      };

  /// JSON sent to the server (the server doesn't need the sync status).
  Map<String, dynamic> toRemoteMap() => {
        'id': id,
        'title': title,
        'amount': amount,
        'category': category.name,
        'date': date.toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'deleted': isDeleted,
      };

  ExpenseModel withStatus(SyncStatus status) => ExpenseModel(
        id: id,
        title: title,
        amount: amount,
        category: category,
        date: date,
        updatedAt: updatedAt,
        syncStatus: status,
        isDeleted: isDeleted,
      );

  /// Plain entity for the domain and presentation layers.
  Expense toEntity() => Expense(
        id: id,
        title: title,
        amount: amount,
        category: category,
        date: date,
        updatedAt: updatedAt,
      );

  @override
  List<Object?> get props => [...super.props, syncStatus, isDeleted];
}
