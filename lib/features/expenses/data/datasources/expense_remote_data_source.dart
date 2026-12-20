import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/error/exceptions.dart';
import '../models/expense_model.dart';

abstract class ExpenseRemoteDataSource {
  /// Creates, updates or (when `isDeleted` is true) deletes on the server.
  Future<void> upsert(ExpenseModel expense);

  /// Everything that changed on the server after [since], including deletes.
  Future<List<ExpenseModel>> fetchChangedSince(DateTime? since);
}

/// Talks to a REST API:
///   PUT /expenses/{id}            body: expense JSON (with "deleted")
///   GET /expenses?since={iso8601} returns: [expense JSON]
class HttpExpenseRemoteDataSource implements ExpenseRemoteDataSource {
  HttpExpenseRemoteDataSource({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  static const _headers = {'Content-Type': 'application/json'};

  @override
  Future<void> upsert(ExpenseModel expense) async {
    try {
      final res = await _client.put(
        Uri.parse('$baseUrl/expenses/${expense.id}'),
        headers: _headers,
        body: jsonEncode(expense.toRemoteMap()),
      );
      if (res.statusCode >= 400) {
        throw ServerException('PUT failed with ${res.statusCode}');
      }
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<ExpenseModel>> fetchChangedSince(DateTime? since) async {
    try {
      final uri = Uri.parse('$baseUrl/expenses').replace(
        queryParameters:
            since == null ? null : {'since': since.toUtc().toIso8601String()},
      );
      final res = await _client.get(uri, headers: _headers);
      if (res.statusCode >= 400) {
        throw ServerException('GET failed with ${res.statusCode}');
      }
      final list = jsonDecode(res.body) as List<dynamic>;
      return list
          .map((e) => ExpenseModel.fromMap(Map<String, dynamic>.from(e as Map))
              .withStatus(SyncStatus.synced))
          .toList();
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}

/// A fake server kept in memory, so the app works without a backend.
/// Swap it for [HttpExpenseRemoteDataSource] by passing API_BASE_URL.
class InMemoryExpenseRemoteDataSource implements ExpenseRemoteDataSource {
  InMemoryExpenseRemoteDataSource({
    this.latency = const Duration(milliseconds: 400),
  });

  final Duration latency;
  final Map<String, Map<String, dynamic>> _store = {};
  final Map<String, DateTime> _receivedAt = {};

  @override
  Future<void> upsert(ExpenseModel expense) async {
    await Future<void>.delayed(latency);
    _store[expense.id] = expense.toRemoteMap();
    _receivedAt[expense.id] = DateTime.now().toUtc();
  }

  @override
  Future<List<ExpenseModel>> fetchChangedSince(DateTime? since) async {
    await Future<void>.delayed(latency);
    return _store.entries
        .where((e) => since == null || _receivedAt[e.key]!.isAfter(since))
        .map((e) => ExpenseModel.fromMap(e.value).withStatus(SyncStatus.synced))
        .toList();
  }
}
