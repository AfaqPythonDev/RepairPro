import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/utils/currency_formatter.dart';
import 'package:repair_pro/widgets/empty_state.dart';
import 'package:repair_pro/widgets/stock_dialogs.dart';
import 'package:repair_pro/widgets/work_entry_dialog.dart';

class WorkLogScreen extends StatelessWidget {
  const WorkLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Repair Work Log', style: theme.textTheme.titleLarge),
      ),
      body: appState.workLogs.isEmpty
          ? const EmptyState(
              icon: Icons.home_repair_service_outlined,
              message: 'No repair work logs added yet. Tap below to log repair service jobs.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: appState.workLogs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final log = appState.workLogs[index];
                final dateStr = DateFormat('MMM d, y • h:mm a').format(log.timestamp);

                return Card(
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                      child: Icon(Icons.build, color: theme.colorScheme.primary),
                    ),
                    title: Text(
                      log.description,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          'Charged: ${formatCurrency(log.chargeAmount)} | Parts: ${formatCurrency(log.partsCost)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateStr,
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurface.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '+${formatCurrency(log.profit)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                                fontSize: 14,
                              ),
                            ),
                            const Text('Net Profit', style: TextStyle(fontSize: 10, color: Colors.grey)),
                          ],
                        ),
                        PopupMenuButton<String>(
                          onSelected: (val) async {
                            if (val == 'edit') {
                              _showAddEditWorkDialog(context, log);
                            } else if (val == 'delete') {
                              final confirm = await showDeleteConfirmationDialog(
                                context,
                                title: 'Delete Work Log',
                                content: 'Are you sure you want to delete this repair work entry?',
                              );
                              if (confirm && context.mounted) {
                                await appState.deleteRepairWork(log.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Repair work log deleted')),
                                );
                              }
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 18),
                                  SizedBox(width: 8),
                                  Text('Edit'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete, color: Colors.red, size: 18),
                                  SizedBox(width: 8),
                                  Text('Delete', style: TextStyle(color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditWorkDialog(context, null),
        icon: const Icon(Icons.add_task),
        label: const Text('Log Service Work'),
      ),
    );
  }

  void _showAddEditWorkDialog(BuildContext context, WorkLog? log) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Service Work Form',
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (context, anim1, anim2) {
        return WorkEntryDialog(workLog: log);
      },
    );
  }
}
