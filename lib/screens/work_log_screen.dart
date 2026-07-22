import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/widgets/empty_state.dart';
import 'package:repair_pro/widgets/stock_dialogs.dart';
import 'package:repair_pro/widgets/work_entry_dialog.dart';

class WorkLogScreen extends StatelessWidget {
  const WorkLogScreen({super.key});

  void _showAddEditWorkDialog(BuildContext context, WorkLog? log) {
    showDialog(
      context: context,
      builder: (context) => WorkEntryDialog(log: log),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();
    final workLogs = appState.workLogs;

    return Scaffold(
      appBar: AppBar(
        title: Text('Repair & Service Log', style: theme.textTheme.titleLarge),
      ),
      body: workLogs.isEmpty
          ? EmptyState(
              icon: Icons.build_outlined,
              message: 'No repair service entries logged yet.',
              action: ElevatedButton.icon(
                onPressed: () => _showAddEditWorkDialog(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Log Repair Work'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: workLogs.length,
              itemBuilder: (context, index) {
                final log = workLogs[index];
                final dateStr = DateFormat('MMM d, yyyy · h:mm a').format(log.timestamp);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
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
                          'Charged: Rs. ${log.chargeAmount.toStringAsFixed(2)} | Parts: Rs. ${log.partsCost.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12),
                        ),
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
                              '+Rs. ${log.profit.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                                fontSize: 15,
                              ),
                            ),
                            const Text('Net Profit', style: TextStyle(fontSize: 10)),
                          ],
                        ),
                        PopupMenuButton<String>(
                          onSelected: (val) async {
                            if (val == 'edit') {
                              _showAddEditWorkDialog(context, log);
                            } else if (val == 'delete') {
                              final confirm = await showDeleteConfirmationDialog(
                                context,
                                title: 'Delete Work Entry',
                                content: 'Are you sure you want to delete this work log?',
                              );
                              if (confirm && context.mounted) {
                                await appState.deleteRepairWork(log.id);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Service log deleted')),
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
        icon: const Icon(Icons.add),
        label: const Text('Log Service'),
      ),
    );
  }
}
