import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/app_state.dart';
import 'package:repair_pro/utils/currency_formatter.dart';

class WorkEntryDialog extends StatefulWidget {
  final WorkLog? log;

  const WorkEntryDialog({super.key, this.log});

  @override
  State<WorkEntryDialog> createState() => _WorkEntryDialogState();
}

class _WorkEntryDialogState extends State<WorkEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _descController;
  late TextEditingController _chargeController;
  late TextEditingController _partsCostController;

  late DateTime _selectedDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _descController = TextEditingController(text: log?.description ?? '');
    _chargeController = TextEditingController(text: log != null ? log.chargeAmount.toStringAsFixed(2) : '');
    _partsCostController = TextEditingController(text: log != null ? log.partsCost.toStringAsFixed(2) : '0.00');
    _selectedDate = log?.timestamp ?? DateTime.now();
  }

  @override
  void dispose() {
    _descController.dispose();
    _chargeController.dispose();
    _partsCostController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final appState = Provider.of<AppState>(context, listen: false);
    final desc = _descController.text.trim();
    final charge = double.tryParse(_chargeController.text) ?? 0.0;
    final partsCost = double.tryParse(_partsCostController.text) ?? 0.0;

    try {
      if (widget.log == null) {
        await appState.addRepairWork(
          description: desc,
          chargeAmount: charge,
          partsCost: partsCost,
          date: _selectedDate,
        );
      } else {
        await appState.updateRepairWork(
          id: widget.log!.id,
          description: desc,
          chargeAmount: charge,
          partsCost: partsCost,
          date: _selectedDate,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.log == null ? 'Service log saved' : 'Service log updated'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving work entry: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.log != null;

    double charge = double.tryParse(_chargeController.text) ?? 0.0;
    double parts = double.tryParse(_partsCostController.text) ?? 0.0;
    double netProfit = charge - parts;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Repair Work' : 'Log Repair / Service'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Work Description *',
                  hintText: 'e.g. Screen replacement for iPhone 13',
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Required';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _chargeController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Charged (Rs.) *',
                        prefixText: 'Rs. ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Required';
                        final n = double.tryParse(val);
                        if (n == null || n < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _partsCostController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Parts Cost (Rs.) ',
                        prefixText: 'Rs. ',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.isEmpty) return null;
                        final n = double.tryParse(val);
                        if (n == null || n < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              // Net Profit Summary Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Work Profit:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      formatCurrency(netProfit),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: netProfit >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Date Picker trigger
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Service Date',
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.calendar_today),
                  ),
                  child: Text(DateFormat('yyyy-MM-dd (EEE)').format(_selectedDate)),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('CANCEL'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('SAVE LOG'),
        ),
      ],
    );
  }
}
