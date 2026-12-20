import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/expense.dart';
import '../providers/expense_provider.dart';
import '../widgets/category_style.dart';
import '../widgets/expense_tile.dart';
import '../widgets/summary_card.dart';
import '../widgets/sync_status_banner.dart';
import 'expense_form_page.dart';

class ExpensesPage extends StatelessWidget {
  const ExpensesPage({super.key});

  Future<void> _openForm(BuildContext context, [Expense? expense]) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ExpenseFormPage(expense: expense)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();

    // Show sync errors once, then clear them.
    final error = p.errorMessage;
    if (error != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(error)));
        p.clearError();
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            tooltip: p.isOnline ? 'Sync now' : 'Offline',
            onPressed: p.isOnline && !p.isSyncing ? p.sync : null,
            icon: p.isSyncing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Badge(
                    isLabelVisible: p.pendingCount > 0,
                    label: Text('${p.pendingCount}'),
                    child: Icon(
                      p.isOnline ? Icons.cloud_done_outlined : Icons.cloud_off,
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: Column(
        children: [
          const SyncStatusBanner(),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: p.sync,
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 96),
                      children: [
                        const SummaryCard(),
                        const _CategoryFilter(),
                        if (p.visibleExpenses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(
                              child: Text(
                                'No expenses here yet.\nTap "Add expense" to start.',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        for (final e in p.visibleExpenses)
                          ExpenseTile(
                            expense: e,
                            onTap: () => _openForm(context, e),
                            onDelete: () {
                              p.deleteExpense(e.id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Deleted "${e.title}"')),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter();

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();

    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: p.categoryFilter == null,
              onSelected: (_) => p.setCategoryFilter(null),
            ),
          ),
          for (final c in ExpenseCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: Icon(c.icon, size: 18, color: c.color),
                label: Text(c.label),
                selected: p.categoryFilter == c,
                onSelected: (selected) =>
                    p.setCategoryFilter(selected ? c : null),
              ),
            ),
        ],
      ),
    );
  }
}
