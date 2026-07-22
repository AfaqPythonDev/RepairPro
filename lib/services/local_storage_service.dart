import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';

class LocalStorageService {
  static const String _itemsKey = 'local_inventory_items';
  static const String _salesKey = 'local_sale_records';
  static const String _workLogsKey = 'local_work_logs';

  Future<void> saveItems(List<InventoryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = items.map((i) => i.toJsonMap()).toList();
    await prefs.setString(_itemsKey, jsonEncode(jsonList));
  }

  Future<List<InventoryItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_itemsKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList.map((m) => InventoryItem.fromJsonMap(Map<String, dynamic>.from(m))).toList();
    } catch (e) {
      print("Error loading local items: $e");
      return [];
    }
  }

  Future<void> saveSales(List<SaleRecord> sales) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = sales.map((s) => s.toJsonMap()).toList();
    await prefs.setString(_salesKey, jsonEncode(jsonList));
  }

  Future<List<SaleRecord>> loadSales() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_salesKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList.map((m) => SaleRecord.fromJsonMap(Map<String, dynamic>.from(m))).toList();
    } catch (e) {
      print("Error loading local sales: $e");
      return [];
    }
  }

  Future<void> saveWorkLogs(List<WorkLog> logs) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = logs.map((w) => w.toJsonMap()).toList();
    await prefs.setString(_workLogsKey, jsonEncode(jsonList));
  }

  Future<List<WorkLog>> loadWorkLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_workLogsKey);
    if (jsonStr == null || jsonStr.isEmpty) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList.map((m) => WorkLog.fromJsonMap(Map<String, dynamic>.from(m))).toList();
    } catch (e) {
      print("Error loading local work logs: $e");
      return [];
    }
  }
}
