import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/firebase_service.dart';
import 'package:repair_pro/services/image_service.dart';

class AppState extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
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
    _initStreams();
  }

  void _initStreams() {
    _firebaseService.watchItems().listen((itemsList) {
      _items = itemsList;
      _isLoading = false;
      notifyListeners();
    }, onError: (error) {
      print("Error listening to items: $error");
      _isLoading = false;
      notifyListeners();
    });

    _firebaseService.watchSales().listen((salesList) {
      _sales = salesList;
      notifyListeners();
    }, onError: (error) {
      print("Error listening to sales: $error");
    });

    _firebaseService.watchWorkLogs().listen((workLogsList) {
      _workLogs = workLogsList;
      notifyListeners();
    }, onError: (error) {
      print("Error listening to work logs: $error");
    });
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
      imageUrl = await _imageService.uploadItemImage(imageFile, 'item_$tempId');
    }

    final newItem = InventoryItem(
      id: '',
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

    await _firebaseService.addItem(newItem);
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
      imageUrl = await _imageService.uploadItemImage(newImageFile, 'item_$id');
    }

    final updatedItem = InventoryItem(
      id: id,
      name: name,
      imageUrl: imageUrl,
      buyingPrice: buyingPrice,
      sellingPrice: sellingPrice,
      quantity: quantity,
      category: category.trim().isEmpty ? 'Uncategorized' : category.trim(),
      notes: notes,
      createdAt: _items.firstWhere((item) => item.id == id).createdAt,
      updatedAt: DateTime.now(),
    );

    await _firebaseService.updateItem(updatedItem);
  }

  Future<void> deleteItem(String id) async {
    await _firebaseService.deleteItem(id);
  }

  Future<void> restockItem(String id, int quantity) async {
    await _firebaseService.restockItem(id, quantity);
  }

  // --- Sales Actions ---

  Future<void> sellItem(InventoryItem item, int quantitySold) async {
    final double profit = (item.sellingPrice - item.buyingPrice) * quantitySold;
    final sale = SaleRecord(
      id: '',
      itemId: item.id,
      itemName: item.name,
      quantity: quantitySold,
      buyingPrice: item.buyingPrice,
      sellingPrice: item.sellingPrice,
      profit: profit,
      timestamp: DateTime.now(),
    );
    await _firebaseService.recordSale(sale);
  }

  // --- Work Log Actions ---

  Future<void> addRepairWork({
    required String description,
    required double chargeAmount,
    required double partsCost,
    required DateTime date,
  }) async {
    final double profit = chargeAmount - partsCost;
    final log = WorkLog(
      id: '',
      description: description,
      chargeAmount: chargeAmount,
      partsCost: partsCost,
      profit: profit,
      timestamp: date,
    );
    await _firebaseService.addWorkLog(log);
  }

  Future<void> updateRepairWork({
    required String id,
    required String description,
    required double chargeAmount,
    required double partsCost,
    required DateTime date,
  }) async {
    final double profit = chargeAmount - partsCost;
    final log = WorkLog(
      id: id,
      description: description,
      chargeAmount: chargeAmount,
      partsCost: partsCost,
      profit: profit,
      timestamp: date,
    );
    await _firebaseService.updateWorkLog(log);
  }

  Future<void> deleteRepairWork(String id) async {
    await _firebaseService.deleteWorkLog(id);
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
