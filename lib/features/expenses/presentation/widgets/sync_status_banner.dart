import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';

/// Shows a strip under the app bar when offline or when changes are queued.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ExpenseProvider>();
    final scheme = Theme.of(context).colorScheme;

    final (IconData icon, String text, Color bg)? state = !p.isOnline
        ? (
            Icons.cloud_off,
            p.pendingCount > 0
                ? 'Offline · ${p.pendingCount} change(s) saved on this device'
                : 'Offline · changes are saved on this device',
            scheme.errorContainer,
          )
        : p.isSyncing
            ? (Icons.sync, 'Syncing…', scheme.secondaryContainer)
            : p.pendingCount > 0
                ? (
                    Icons.cloud_upload,
                    '${p.pendingCount} change(s) waiting to sync',
                    scheme.tertiaryContainer,
                  )
                : null;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: state == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              color: state.$3,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(state.$1, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(state.$2)),
                ],
              ),
            ),
    );
  }
}
