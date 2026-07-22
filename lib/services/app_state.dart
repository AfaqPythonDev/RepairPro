import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/local_storage_service.dart';
import 'package:repair_pro/services/image_service.dart';

class AppState extends ChangeNotifier {
  final LocalStorageService _localStorage = LocalStorageService();
  final ImageService _imageService = ImageService();

  List<InventoryItem> _items = [];
  List<SaleRecord> _sales = [];
  List<WorkLog> _workLogs = [];

  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  List<InventoryItem> get items => _items;
  List<SaleRecord> get sales => _sales;
  List<WorkLog> get workLogs => _workLogs;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  AppState() {
    _loadLocalData();
  }

  Future<void> _loadLocalData() async {
    try {
      _items = await _localStorage.loadItems();
      _sales = await _localStorage.loadSales();
      _workLogs = await _localStorage.loadWorkLogs();
    } catch (e) {
      print("Error loading local data: $e");
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _saveItems() async {
    await _localStorage.saveItems(_items);
  }

  Future<void> _saveSales() async {
    await _localStorage.saveSales(_sales);
  }

  Future<void> _saveWorkLogs() async {
    await _localStorage.saveWorkLogs(_workLogs);
  }

  // --- Filtering & Search Logic ---

  void updateSearchQuery(String query) {
    _searchQuery = query.trim();
    notifyListeners();
  }

  void updateSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  // Get filtered inventory items based on category and search query
  List<InventoryItem> get filteredItems {
    return _items.where((item) {
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.notes.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.category.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesCategory = _selectedCategory == 'All' || item.category == _selectedCategory;
      
      return matchesSearch && matchesCategory;
    }).toList();
  }

  // Get distinct list of categories from inventory
  List<String> get categories {
    final Set<String> uniqueCategories = {'All'};
    for (var item in _items) {
      if (item.category.isNotEmpty) {
        uniqueCategories.add(item.category);
      }
    }
    return uniqueCategories.toList()..sort();
  }

  // Get low-stock items count
  int get lowStockCount {
    return _items.where((item) => item.isLowStock).length;
  }

  // --- Image Pick Utility ---

  Future<XFile?> pickImage(ImageSource source) {
    return _imageService.pickImage(source);
  }

  // --- Inventory Item Operations ---

  Future<void> addNewItem({
    required String name,
    required double buyingPrice,
    required double sellingPrice,
    required int quantity,
    required String category,
    required String notes,
    File? imageFile,
  }) async {
    String imageUrl = '';
    final String tempId = DateTime.now().millisecondsSinceEpoch.toString();

    if (imageFile != null) {
      // Save image locally instead of Firebase Storage
      imageUrl = imageFile.path;
    }

    final newItem = InventoryItem(
      id: 'item_$tempId',
      name: name,
      imageUrl: imageUrl,
      buyingPrice: buyingPrice,
      sellingPrice: sellingPrice,
      quantity: quantity,
      category: category.trim().isEmpty ? 'Uncategorized' : category.trim(),
      notes: notes,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _items.add(newItem);
    await _saveItems();
    notifyListeners();
  }

  Future<void> updateExistingItem({
    required String id,
    required String name,
    required double buyingPrice,
    required double sellingPrice,
    required int quantity,
    required String category,
    required String notes,
    required String currentImageUrl,
    File? newImageFile,
  }) async {
    String imageUrl = currentImageUrl;
    if (newImageFile != null) {
      imageUrl = newImageFile.path;
    }

    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) throw Exception("Item not found");

    final updatedItem = InventoryItem(
      id: id,
      name: name,
      imageUrl: imageUrl,
      buyingPrice: buyingPrice,
      sellingPrice: sellingPrice,
      quantity: quantity,
      category: category.trim().isEmpty ? 'Uncategorized' : category.trim(),
      notes: notes,
      createdAt: _items[index].createdAt,
      updatedAt: DateTime.now(),
    );

    _items[index] = updatedItem;
    await _saveItems();
    notifyListeners();
  }

  Future<void> deleteItem(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _saveItems();
    notifyListeners();
  }

  Future<void> restockItem(String id, int addedQuantity) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index == -1) throw Exception("Item not found");

    final item = _items[index];
    _items[index] = item.copyWith(
      quantity: item.quantity + addedQuantity,
      updatedAt: DateTime.now(),
    );
    await _saveItems();
    notifyListeners();
  }

  // --- Sales Actions ---

  Future<void> sellItem(InventoryItem item, int quantitySold) async {
    // Check stock
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) throw Exception("Item not found");
    if (_items[index].quantity < quantitySold) {
      throw Exception("Insufficient stock! Available: ${_items[index].quantity}");
    }

    final double profit = (item.sellingPrice - item.buyingPrice) * quantitySold;
    final String saleId = 'sale_${DateTime.now().millisecondsSinceEpoch}';

    final sale = SaleRecord(
      id: saleId,
      itemId: item.id,
      itemName: item.name,
      quantity: quantitySold,
      buyingPrice: item.buyingPrice,
      sellingPrice: item.sellingPrice,
      profit: profit,
      timestamp: DateTime.now(),
    );

    // Decrease stock
    _items[index] = _items[index].copyWith(
      quantity: _items[index].quantity - quantitySold,
      updatedAt: DateTime.now(),
    );

    _sales.insert(0, sale);
    await _saveItems();
    await _saveSales();
    notifyListeners();
  }

  // --- Work Log Actions ---

  Future<void> addRepairWork({
    required String description,
    required double chargeAmount,
    required double partsCost,
    required DateTime date,
  }) async {
    final double profit = chargeAmount - partsCost;
    final String logId = 'work_${DateTime.now().millisecondsSinceEpoch}';

    final log = WorkLog(
      id: logId,
      description: description,
      chargeAmount: chargeAmount,
      partsCost: partsCost,
      profit: profit,
      timestamp: date,
    );

    _workLogs.insert(0, log);
    await _saveWorkLogs();
    notifyListeners();
  }

  Future<void> updateRepairWork({
    required String id,
    required String description,
    required double chargeAmount,
    required double partsCost,
    required DateTime date,
  }) async {
    final double profit = chargeAmount - partsCost;
    final index = _workLogs.indexWhere((log) => log.id == id);
    if (index == -1) throw Exception("Work log not found");

    final log = WorkLog(
      id: id,
      description: description,
      chargeAmount: chargeAmount,
      partsCost: partsCost,
      profit: profit,
      timestamp: date,
    );

    _workLogs[index] = log;
    await _saveWorkLogs();
    notifyListeners();
  }

  Future<void> deleteRepairWork(String id) async {
    _workLogs.removeWhere((log) => log.id == id);
    await _saveWorkLogs();
    notifyListeners();
  }

  // --- Analytics & Statistics Calculations ---

  // Helper to check if two DateTimes are on the same day
  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  // TODAY Dashboard calculations
  List<SaleRecord> get todaySales {
    final now = DateTime.now();
    return _sales.where((sale) => _isSameDay(sale.timestamp, now)).toList();
  }

  List<WorkLog> get todayWorkLogs {
    final now = DateTime.now();
    return _workLogs.where((log) => _isSameDay(log.timestamp, now)).toList();
  }

  double get todayRevenue {
    double saleRevenue = todaySales.fold(0.0, (sum, sale) => sum + sale.totalRevenue);
    double workRevenue = todayWorkLogs.fold(0.0, (sum, log) => sum + log.chargeAmount);
    return saleRevenue + workRevenue;
  }

  double get todayProfit {
    double saleProfit = todaySales.fold(0.0, (sum, sale) => sum + sale.profit);
    double workProfit = todayWorkLogs.fold(0.0, (sum, log) => sum + log.profit);
    return saleProfit + workProfit;
  }

  // Selected Day Calculations (for History Screen)
  List<SaleRecord> getSalesForDay(DateTime date) {
    return _sales.where((sale) => _isSameDay(sale.timestamp, date)).toList();
  }

  List<WorkLog> getWorkLogsForDay(DateTime date) {
    return _workLogs.where((log) => _isSameDay(log.timestamp, date)).toList();
  }

  double getRevenueForDay(DateTime date) {
    double saleRevenue = getSalesForDay(date).fold(0.0, (sum, sale) => sum + sale.totalRevenue);
    double workRevenue = getWorkLogsForDay(date).fold(0.0, (sum, log) => sum + log.chargeAmount);
    return saleRevenue + workRevenue;
  }

  double getProfitForDay(DateTime date) {
    double saleProfit = getSalesForDay(date).fold(0.0, (sum, sale) => sum + sale.profit);
    double workProfit = getWorkLogsForDay(date).fold(0.0, (sum, log) => sum + log.profit);
    return saleProfit + workProfit;
  }

  // Get set of unique dates where transactions occurred (to display history dates)
  List<DateTime> get transactionDays {
    final List<DateTime> days = [];
    final Set<String> dayKeys = {};

    for (var sale in _sales) {
      final key = "${sale.timestamp.year}-${sale.timestamp.month}-${sale.timestamp.day}";
      if (!dayKeys.contains(key)) {
        dayKeys.add(key);
        days.add(DateTime(sale.timestamp.year, sale.timestamp.month, sale.timestamp.day));
      }
    }

    for (var log in _workLogs) {
      final key = "${log.timestamp.year}-${log.timestamp.month}-${log.timestamp.day}";
      if (!dayKeys.contains(key)) {
        dayKeys.add(key);
        days.add(DateTime(log.timestamp.year, log.timestamp.month, log.timestamp.day));
      }
    }

    // Sort descending (most recent days first)
    days.sort((a, b) => b.compareTo(a));
    return days;
  }
}
