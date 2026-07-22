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
                return _WorkLogCard(
                  log: log,
                  onEdit: () => _showAddEditWorkDialog(context, log),
                  onDelete: () async {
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
                  },
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddEditWorkDialog(context, null),
        icon: const Icon(Icons.add_task),
        label: const Text(
          'Log Service Work',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
        return WorkEntryDialog(log: log);
      },
    );
  }
}

class _WorkLogCard extends StatelessWidget {
  final WorkLog log;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _WorkLogCard({
    required this.log,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateStr = DateFormat('MMM d, y • h:mm a').format(log.timestamp);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withOpacity(0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Description & Popup Menu
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon Badge
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.build_circle_outlined,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),

              // Title Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log.description,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ],
                ),
              ),

              // Popup Options Menu
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_vert, color: Colors.grey.shade600, size: 20),
                onSelected: (val) {
                  if (val == 'edit') {
                    onEdit();
                  } else if (val == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Edit Service Log'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.red, size: 18),
                        SizedBox(width: 8),
                        Text('Delete Entry', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),

          // Bottom Stats Breakdown Row (Charged vs Parts Cost vs Net Profit)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Charged & Parts Cost Info Column
              Row(
                children: [
                  _buildStatTag('Charged', formatCurrency(log.chargeAmount), theme.colorScheme.onSurface),
                  const SizedBox(width: 8),
                  _buildStatTag('Parts Cost', formatCurrency(log.partsCost), Colors.grey.shade700),
                ],
              ),

              // Net Profit Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF10B981).withOpacity(0.3),
                    width: 0.5,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.trending_up, size: 12, color: Color(0xFF059669)),
                    const SizedBox(width: 4),
                    Text(
                      '+${formatCurrency(log.profit)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF059669),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatTag(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade500,
            letterSpacing: 0.5,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
