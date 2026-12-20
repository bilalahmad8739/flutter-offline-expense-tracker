import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/network/connectivity_service.dart';
import 'features/expenses/data/datasources/expense_local_data_source.dart';
import 'features/expenses/data/datasources/expense_remote_data_source.dart';
import 'features/expenses/data/repositories/expense_repository_impl.dart';
import 'features/expenses/domain/repositories/expense_repository.dart';
import 'features/expenses/presentation/pages/expenses_page.dart';
import 'features/expenses/presentation/providers/expense_provider.dart';

/// Pass `--dart-define=API_BASE_URL=https://your-api.com` to sync with a
/// real server. Without it, a fake in-memory server is used.
const _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  final expensesBox =
      await Hive.openBox<dynamic>(HiveExpenseLocalDataSource.expensesBoxName);
  final metaBox =
      await Hive.openBox<dynamic>(HiveExpenseLocalDataSource.metaBoxName);

  final connectivity = ConnectivityPlusService();
  final ExpenseRemoteDataSource remote = _apiBaseUrl.isEmpty
      ? InMemoryExpenseRemoteDataSource()
      : HttpExpenseRemoteDataSource(baseUrl: _apiBaseUrl);

  final repository = ExpenseRepositoryImpl(
    local: HiveExpenseLocalDataSource(expensesBox, metaBox),
    remote: remote,
    connectivity: connectivity,
  );

  runApp(ExpenseTrackerApp(
    repository: repository,
    connectivity: connectivity,
  ));
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({
    super.key,
    required this.repository,
    required this.connectivity,
  });

  final ExpenseRepository repository;
  final ConnectivityService connectivity;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ExpenseRepository>.value(value: repository),
        Provider<ConnectivityService>.value(value: connectivity),
        ChangeNotifierProvider(
          create: (_) => ExpenseProvider(
            repository: repository,
            connectivity: connectivity,
          )..init(),
        ),
      ],
      child: MaterialApp(
        title: 'Offline Expense Tracker',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.teal,
          brightness: Brightness.dark,
        ),
        home: const ExpensesPage(),
      ),
    );
  }
}
