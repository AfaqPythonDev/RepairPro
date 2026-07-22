import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';
import 'package:repair_pro/services/local_storage_service.dart';
import 'package:repair_pro/services/firebase_service.dart';
import 'package:repair_pro/services/image_service.dart';

class AppState extends ChangeNotifier {
  final LocalStorageService _localStorage = LocalStorageService();
  final FirebaseService _firebaseService = FirebaseService();
  final ImageService _imageService = ImageService();

  List<InventoryItem> _items = [];
  List<SaleRecord> _sales = [];
  List<WorkLog> _workLogs = [];

  bool _isLoading = true;
  bool _firebaseAvailable = false;
  String _searchQuery = '';
  String _selectedCategory = 'All';

  List<InventoryItem> get items => _items;
  List<SaleRecord> get sales => _sales;
  List<WorkLog> get workLogs => _workLogs;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;

  AppState() {
    _initData();
  }

  Future<void> _initData() async {
    // 1. Load local data first (instant)
    try {
      _items = await _localStorage.loadItems();
      _sales = await _localStorage.loadSales();
      _workLogs = await _localStorage.loadWorkLogs();
    } catch (e) {
      print("Error loading local data: $e");
    }
    _isLoading = false;
    notifyListeners();

    // 2. Try to sync from Firebase in background
    _initFirebaseSync();
  }

  Future<void> _initFirebaseSync() async {
    try {
      // Listen to Firebase streams and merge data
      _firebaseService.watchItems().listen((firebaseItems) {
        _firebaseAvailable = true;
        if (firebaseItems.isNotEmpty) {
          _items = firebaseItems;
          _localStorage.saveItems(_items);
          notifyListeners();
        } else if (_items.isNotEmpty) {
          // Local has data but Firebase is empty — push local to Firebase
          _pushAllItemsToFirebase();
        }
      }, onError: (error) {
        print("Firebase items stream error: $error");
        _firebaseAvailable = false;
      });

      _firebaseService.watchSales().listen((firebaseSales) {
        _firebaseAvailable = true;
        if (firebaseSales.isNotEmpty) {
          _sales = firebaseSales;
          _localStorage.saveSales(_sales);
          notifyListeners();
        } else if (_sales.isNotEmpty) {
          _pushAllSalesToFirebase();
        }
      }, onError: (error) {
        print("Firebase sales stream error: $error");
      });

      _firebaseService.watchWorkLogs().listen((firebaseLogs) {
        _firebaseAvailable = true;
        if (firebaseLogs.isNotEmpty) {
          _workLogs = firebaseLogs;
          _localStorage.saveWorkLogs(_workLogs);
          notifyListeners();
        } else if (_workLogs.isNotEmpty) {
          _pushAllWorkLogsToFirebase();
        }
      }, onError: (error) {
        print("Firebase work logs stream error: $error");
      });
    } catch (e) {
      print("Firebase sync init failed: $e");
      _firebaseAvailable = false;
    }
  }

  // Push existing local data to Firebase (first-time sync)
  Future<void> _pushAllItemsToFirebase() async {
    for (var item in _items) {
      try {
        await _firebaseService.addItem(item);
      } catch (e) {
        print("Error pushing item to Firebase: $e");
      }
    }
  }

  Future<void> _pushAllSalesToFirebase() async {
    for (var sale in _sales) {
      try {
        await _firebaseService.recordSaleDirectly(sale);
      } catch (e) {
        print("Error pushing sale to Firebase: $e");
      }
    }
  }

  Future<void> _pushAllWorkLogsToFirebase() async {
    for (var log in _workLogs) {
      try {
        await _firebaseService.addWorkLog(log);
      } catch (e) {
        print("Error pushing work log to Firebase: $e");
      }
    }
  }

  // Save to local + try Firebase in background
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

  List<InventoryItem> get filteredItems {
    return _items.where((item) {
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.notes.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.category.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesCategory = _selectedCategory == 'All' || item.category == _selectedCategory;
      
      return matchesSearch && matchesCategory;
    }).toList();
  }

  List<String> get categories {
    final Set<String> uniqueCategories = {'All'};
    for (var item in _items) {
      if (item.category.isNotEmpty) {
        uniqueCategories.add(item.category);
      }
    }
    return uniqueCategories.toList()..sort();
  }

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
      imageUrl = await _imageService.processImageForStorage(imageFile);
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

    // Save locally first (instant)
    _items.add(newItem);
    await _saveItems();
    notifyListeners();

    // Sync to Firebase in background
    try {
      await _firebaseService.addItem(newItem);
    } catch (e) {
      print("Firebase sync error (addItem): $e");
    }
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
      imageUrl = await _imageService.processImageForStorage(newImageFile);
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

    try {
      await _firebaseService.updateItem(updatedItem);
    } catch (e) {
      print("Firebase sync error (updateItem): $e");
    }
  }

  Future<void> deleteItem(String id) async {
    _items.removeWhere((item) => item.id == id);
    await _saveItems();
    notifyListeners();

    try {
      await _firebaseService.deleteItem(id);
    } catch (e) {
      print("Firebase sync error (deleteItem): $e");
    }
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

    try {
      await _firebaseService.restockItem(id, addedQuantity);
    } catch (e) {
      print("Firebase sync error (restockItem): $e");
    }
  }

  // --- Sales Actions ---

  Future<void> sellItem(InventoryItem item, int quantitySold) async {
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

    // Update local state immediately
    _items[index] = _items[index].copyWith(
      quantity: _items[index].quantity - quantitySold,
      updatedAt: DateTime.now(),
    );
    _sales.insert(0, sale);
    await _saveItems();
    await _saveSales();
    notifyListeners();

    // Sync to Firebase in background
    try {
      await _firebaseService.recordSale(sale);
    } catch (e) {
      print("Firebase sync error (sellItem): $e");
    }
  }

  Future<void> deleteSaleRecord(String id, {bool restoreStock = true}) async {
    final index = _sales.indexWhere((sale) => sale.id == id);
    if (index != -1) {
      final sale = _sales[index];
      
      if (restoreStock) {
        final itemIndex = _items.indexWhere((i) => i.id == sale.itemId);
        if (itemIndex != -1) {
          _items[itemIndex] = _items[itemIndex].copyWith(
            quantity: _items[itemIndex].quantity + sale.quantity,
            updatedAt: DateTime.now(),
          );
          await _saveItems();
        }
      }

      _sales.removeAt(index);
      await _saveSales();
      notifyListeners();

      try {
        await _firebaseService.deleteSaleRecord(id);
      } catch (e) {
        print("Firebase sync error (deleteSaleRecord): $e");
      }
    }
  }

  Future<void> deleteDayHistory(DateTime date) async {
    final salesToDelete = getSalesForDay(date);
    for (var sale in salesToDelete) {
      await deleteSaleRecord(sale.id, restoreStock: false);
    }

    final logsToDelete = getWorkLogsForDay(date);
    for (var log in logsToDelete) {
      await deleteRepairWork(log.id);
    }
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

    try {
      await _firebaseService.addWorkLog(log);
    } catch (e) {
      print("Firebase sync error (addWorkLog): $e");
    }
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

    try {
      await _firebaseService.updateWorkLog(log);
    } catch (e) {
      print("Firebase sync error (updateWorkLog): $e");
    }
  }

  Future<void> deleteRepairWork(String id) async {
    _workLogs.removeWhere((log) => log.id == id);
    await _saveWorkLogs();
    notifyListeners();

    try {
      await _firebaseService.deleteWorkLog(id);
    } catch (e) {
      print("Firebase sync error (deleteWorkLog): $e");
    }
  }

  // --- Analytics & Statistics Calculations ---

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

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

    days.sort((a, b) => b.compareTo(a));
    return days;
  }
}
