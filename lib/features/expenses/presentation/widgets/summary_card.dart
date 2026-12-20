import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/formatters.dart';
import '../providers/expense_provider.dart';
import 'category_style.dart';

/// Month selector, month total and a per-category breakdown.
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final theme = Theme.of(context);
    final total = p.monthTotal;
    final totals = p.totalsByCategory;

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => p.changeMonth(-1),
                ),
                Expanded(
                  child: Text(
                    Formatters.month(p.selectedMonth),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => p.changeMonth(1),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                Formatters.money(total),
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Center(
              child: Text(
                'spent this month',
                style: theme.textTheme.bodySmall,
              ),
            ),
            if (totals.isNotEmpty) const SizedBox(height: 16),
            for (final entry in totals.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(entry.key.icon, size: 18, color: entry.key.color),
                    const SizedBox(width: 8),
                    SizedBox(width: 96, child: Text(entry.key.label)),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : entry.value / total,
                          minHeight: 8,
                          color: entry.key.color,
                          backgroundColor:
                              entry.key.color.withValues(alpha: 0.15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(Formatters.money(entry.value)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
