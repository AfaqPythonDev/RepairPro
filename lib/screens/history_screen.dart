import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/utils/currency_formatter.dart';
import 'package:repair_pro/widgets/empty_state.dart';
import 'package:repair_pro/widgets/stock_dialogs.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    final transactionDays = appState.transactionDays;

    if (transactionDays.isNotEmpty &&
        (_selectedDate == null || !transactionDays.any((d) => _isSameDay(d, _selectedDate!)))) {
      _selectedDate = transactionDays.first;
    }

    final selectedSales = _selectedDate != null ? appState.getSalesForDay(_selectedDate!) : [];
    final selectedWorkLogs = _selectedDate != null ? appState.getWorkLogsForDay(_selectedDate!) : [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Sales & Service History', style: theme.textTheme.titleLarge),
        backgroundColor: theme.scaffoldBackgroundColor,
      ),
      body: transactionDays.isEmpty
          ? const EmptyState(
              icon: Icons.history_toggle_off,
              message: 'No sales or repair history recorded yet.',
            )
          : Column(
              children: [
                // Date Selector Chips Header
                Container(
                  height: 48,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: transactionDays.length,
                    itemBuilder: (context, index) {
                      final day = transactionDays[index];
                      final isSelected = _selectedDate != null && _isSameDay(day, _selectedDate!);
                      final isToday = _isSameDay(day, DateTime.now());

                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          showCheckmark: false,
                          avatar: Icon(
                            isToday ? Icons.today : Icons.calendar_today_outlined,
                            size: 14,
                            color: isSelected ? Colors.white : theme.colorScheme.primary,
                          ),
                          label: Text(
                            isToday ? 'Today' : DateFormat('EEE, MMM d').format(day),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: theme.colorScheme.primary,
                          backgroundColor: Colors.white,
                          side: BorderSide(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : Colors.grey.withOpacity(0.25),
                          ),
                          onSelected: (_) {
                            setState(() {
                              _selectedDate = day;
                            });
                          },
                        ),
                      );
                    },
                  ),
                ),

                // Selected Day Analytics & Details List
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_selectedDate != null) ...[
                          // Daily Totals Premium Header Dashboard Card
                          Builder(builder: (context) {
                            final dayRevenue = appState.getRevenueForDay(_selectedDate!);
                            final dayProfit = appState.getProfitForDay(_selectedDate!);
                            final isToday = _isSameDay(_selectedDate!, DateTime.now());
                            final dateLabel = DateFormat('EEEE, MMMM d, y').format(_selectedDate!);

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.withOpacity(0.18)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top Date Header Row with Delete Day History Action
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.calendar_month_outlined,
                                              size: 18,
                                              color: theme.colorScheme.primary,
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                dateLabel,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            if (isToday) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF10B981).withOpacity(0.12),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: const Text(
                                                  'Today',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF059669),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),

                                      // Delete Entire Day History Button
                                      PopupMenuButton<String>(
                                        padding: EdgeInsets.zero,
                                        icon: Icon(Icons.more_vert, color: Colors.grey.shade600, size: 18),
                                        onSelected: (val) async {
                                          if (val == 'delete_day') {
                                            final confirm = await showDeleteConfirmationDialog(
                                              context,
                                              title: 'Delete History for $dateLabel',
                                              content: 'Are you sure you want to delete ALL sales and repair service entries for $dateLabel? This action cannot be undone.',
                                            );
                                            if (confirm && context.mounted) {
                                              await appState.deleteDayHistory(_selectedDate!);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(content: Text('Cleared history for $dateLabel')),
                                              );
                                            }
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          const PopupMenuItem(
                                            value: 'delete_day',
                                            child: Row(
                                              children: [
                                                Icon(Icons.delete_sweep_outlined, color: Colors.red, size: 18),
                                                SizedBox(width: 8),
                                                Text('Clear Day History', style: TextStyle(color: Colors.red)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 12),
                                  Divider(height: 1, color: Colors.grey.withOpacity(0.2)),
                                  const SizedBox(height: 12),

                                  // Two Side-by-Side Stat Blocks
                                  Row(
                                    children: [
                                      // Revenue Block
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary.withOpacity(0.06),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: theme.colorScheme.primary.withOpacity(0.15),
                                              width: 0.5,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Icon(
                                                    Icons.payments_outlined,
                                                    size: 12,
                                                    color: theme.colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    'REVENUE',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: theme.colorScheme.primary,
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: Alignment.centerLeft,
                                                child: Text(
                                                  formatCurrency(dayRevenue),
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.colorScheme.primary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),

                                      const SizedBox(width: 10),

                                      // Profit Block
                                      Expanded(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981).withOpacity(0.06),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: const Color(0xFF10B981).withOpacity(0.2),
                                              width: 0.5,
                                            ),
                                          ),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              const Row(
                                                children: [
                                                  Icon(
                                                    Icons.trending_up,
                                                    size: 12,
                                                    color: Color(0xFF059669),
                                                  ),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'PROFIT',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: Color(0xFF059669),
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: Alignment.centerLeft,
                                                child: Text(
                                                  '+${formatCurrency(dayProfit)}',
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF059669),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),

                          const SizedBox(height: 20),
                        ],

                        // Item Sales List
                        if (selectedSales.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Item Sales',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '${selectedSales.length} items',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: selectedSales.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              return _HistorySaleCard(sale: selectedSales[index]);
                            },
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Repair Work Logs List
                        if (selectedWorkLogs.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Repair Services Logged',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                '${selectedWorkLogs.length} jobs',
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: selectedWorkLogs.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              return _HistoryWorkCard(log: selectedWorkLogs[index]);
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _HistorySaleCard extends StatelessWidget {
  final SaleRecord sale;

  const _HistorySaleCard({required this.sale});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;
    final timeStr = DateFormat('h:mm a').format(sale.timestamp);
    final appState = Provider.of<AppState>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.shopping_bag_outlined, color: primaryColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sale.itemName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  'Time: $timeStr  •  Qty: ${sale.quantity}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrency(sale.totalRevenue),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Profit: +${formatCurrency(sale.profit)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          // Options Menu Button (Delete Sale Record)
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_vert, color: Colors.grey.shade500, size: 18),
            onSelected: (val) async {
              if (val == 'delete') {
                final confirm = await showDeleteConfirmationDialog(
                  context,
                  title: 'Delete Sale Record',
                  content: 'Are you sure you want to delete this sale record for "${sale.itemName}"? Stock will be restored to inventory.',
                );
                if (confirm && context.mounted) {
                  await appState.deleteSaleRecord(sale.id, restoreStock: true);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Sale record deleted & stock restored for "${sale.itemName}"')),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Text('Delete Sale Record', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryWorkCard extends StatelessWidget {
  final WorkLog log;

  const _HistoryWorkCard({required this.log});

  @override
  Widget build(BuildContext context) {
    final timeStr = DateFormat('h:mm a').format(log.timestamp);
    final appState = Provider.of<AppState>(context, listen: false);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.build_circle_outlined, color: Colors.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  'Time: $timeStr  •  Parts: ${formatCurrency(log.partsCost)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatCurrency(log.chargeAmount),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'Profit: +${formatCurrency(log.profit)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF059669),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          // Options Menu Button (Delete Repair Log)
          PopupMenuButton<String>(
            padding: EdgeInsets.zero,
            icon: Icon(Icons.more_vert, color: Colors.grey.shade500, size: 18),
            onSelected: (val) async {
              if (val == 'delete') {
                final confirm = await showDeleteConfirmationDialog(
                  context,
                  title: 'Delete Repair Service Entry',
                  content: 'Are you sure you want to delete this repair service log?',
                );
                if (confirm && context.mounted) {
                  await appState.deleteRepairWork(log.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Repair service entry deleted')),
                  );
                }
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, color: Colors.red, size: 18),
                    SizedBox(width: 8),
                    Text('Delete Repair Log', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
