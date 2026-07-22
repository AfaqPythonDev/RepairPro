import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/utils/currency_formatter.dart';
import 'package:repair_pro/widgets/empty_state.dart';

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
      ),
      body: transactionDays.isEmpty
          ? const EmptyState(
              icon: Icons.history_toggle_off,
              message: 'No sales or repair history recorded yet.',
            )
          : Column(
              children: [
                // Date Selector Header Carousel
                Container(
                  height: 65,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: transactionDays.length,
                    itemBuilder: (context, index) {
                      final day = transactionDays[index];
                      final isSelected = _selectedDate != null && _isSameDay(day, _selectedDate!);
                      final isToday = _isSameDay(day, DateTime.now());

                      return Padding(
                        padding: const EdgeInsets.only(right: 10.0),
                        child: ChoiceChip(
                          showCheckmark: false,
                          label: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isToday ? 'Today' : DateFormat('EEE, MMM d').format(day),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.white : theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                          selected: isSelected,
                          selectedColor: theme.colorScheme.primary,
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

                const Divider(height: 1),

                // Selected Day Analytics & Details List
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_selectedDate != null) ...[
                          // Daily Totals Header Card
                          Builder(builder: (context) {
                            final dayRevenue = appState.getRevenueForDay(_selectedDate!);
                            final dayProfit = appState.getProfitForDay(_selectedDate!);
                            return Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate!),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        if (_isSameDay(_selectedDate!, DateTime.now()))
                                          const Text(
                                            'Today',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.green,
                                            ),
                                          ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Revenue: ${formatCurrency(dayRevenue)}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                        ),
                                        Text(
                                          'Profit: +${formatCurrency(dayProfit)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),

                          const SizedBox(height: 16),
                        ],

                        // Item Sales List
                        if (selectedSales.isNotEmpty) ...[
                          Text(
                            'Item Sales (${selectedSales.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...selectedSales.map((sale) => Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: theme.colorScheme.primary.withOpacity(0.12),
                                    child: Icon(Icons.shopping_bag, color: theme.colorScheme.primary, size: 18),
                                  ),
                                  title: Text(
                                    sale.itemName,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Time: ${DateFormat('h:mm a').format(sale.timestamp)} | Qty: ${sale.quantity}',
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatCurrency(sale.totalRevenue),
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'Profit: +${formatCurrency(sale.profit)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )),
                          const SizedBox(height: 16),
                        ],

                        // Repair Work Logs List
                        if (selectedWorkLogs.isNotEmpty) ...[
                          Text(
                            'Repair Services Logged (${selectedWorkLogs.length})',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...selectedWorkLogs.map((log) => Card(
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Colors.blue,
                                    child: Icon(Icons.build, color: Colors.white, size: 18),
                                  ),
                                  title: Text(
                                    log.description,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    'Time: ${DateFormat('h:mm a').format(log.timestamp)} | Parts: ${formatCurrency(log.partsCost)}',
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        formatCurrency(log.chargeAmount),
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'Profit: +${formatCurrency(log.profit)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )),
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
