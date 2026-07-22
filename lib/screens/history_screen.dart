import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/widgets/empty_state.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _selectCalendarDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final appState = context.watch<AppState>();

    final transactionDays = appState.transactionDays;
    final daySales = appState.getSalesForDay(_selectedDate);
    final dayWorkLogs = appState.getWorkLogsForDay(_selectedDate);
    final dayRevenue = appState.getRevenueForDay(_selectedDate);
    final dayProfit = appState.getProfitForDay(_selectedDate);

    final isTodaySelected = DateFormat('yyyy-MM-dd').format(_selectedDate) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text('Sales & Work History', style: theme.textTheme.titleLarge),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () => _selectCalendarDate(context),
            tooltip: 'Pick Date',
          ),
        ],
      ),
      body: Column(
        children: [
          // Transaction Dates Horizontal List
          if (transactionDays.isNotEmpty)
            SizedBox(
              height: 54,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: transactionDays.length,
                itemBuilder: (context, index) {
                  final date = transactionDays[index];
                  final isSelected = DateFormat('yyyy-MM-dd').format(date) ==
                      DateFormat('yyyy-MM-dd').format(_selectedDate);

                  final dateStr = DateFormat('MMM d, yyyy').format(date);

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(dateStr),
                      selected: isSelected,
                      onSelected: (_) {
                        setState(() {
                          _selectedDate = date;
                        });
                      },
                    ),
                  );
                },
              ),
            ),

          // Date Header Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: theme.colorScheme.primary.withOpacity(0.08),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    if (isTodaySelected)
                      const Text(
                        'TODAY',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Revenue: Rs. ${dayRevenue.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                        Text(
                          'Profit: +Rs. ${dayProfit.toStringAsFixed(2)}',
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
              ],
            ),
          ),

          // Details List for Selected Date
          Expanded(
            child: (daySales.isEmpty && dayWorkLogs.isEmpty)
                ? const EmptyState(
                    icon: Icons.history,
                    message: 'No transactions recorded for this date.',
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (daySales.isNotEmpty) ...[
                        Text(
                          'Products Sold (${daySales.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...daySales.map((sale) => Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.shopping_bag, size: 18),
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
                                      'Rs. ${sale.totalRevenue.toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Profit: +Rs. ${sale.profit.toStringAsFixed(2)}',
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
                      if (dayWorkLogs.isNotEmpty) ...[
                        Text(
                          'Repair Services Logged (${dayWorkLogs.length})',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...dayWorkLogs.map((log) => Card(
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
                                  'Time: ${DateFormat('h:mm a').format(log.timestamp)} | Parts: Rs. ${log.partsCost.toStringAsFixed(2)}',
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      'Rs. ${log.chargeAmount.toStringAsFixed(2)}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Profit: +Rs. ${log.profit.toStringAsFixed(2)}',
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
        ],
      ),
    );
  }
}
