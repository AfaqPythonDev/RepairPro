import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:repair_pro/models/inventory_item.dart';
import 'package:repair_pro/models/sale_record.dart';
import 'package:repair_pro/models/work_log.dart';

class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  FirebaseService() {
    // Configure Firestore offline persistence
    _firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  // --- Inventory Item Operations ---

  CollectionReference<Map<String, dynamic>> get _itemsCollection =>
      _firestore.collection('items');

  Stream<List<InventoryItem>> watchItems() {
    return _itemsCollection
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => InventoryItem.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addItem(InventoryItem item) async {
    final docRef = _itemsCollection.doc();
    final itemWithId = item.copyWith(id: docRef.id);
    await docRef.set(itemWithId.toMap());
  }

  Future<void> updateItem(InventoryItem item) async {
    await _itemsCollection.doc(item.id).update(item.toMap());
  }

  Future<void> deleteItem(String itemId) async {
    await _itemsCollection.doc(itemId).delete();
  }

  Future<void> restockItem(String itemId, int addedQuantity) async {
    await _firestore.runTransaction((transaction) async {
      final docRef = _itemsCollection.doc(itemId);
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) {
        throw Exception("Item does not exist!");
      }
      final currentQuantity = snapshot.data()?['quantity'] ?? 0;
      transaction.update(docRef, {
        'quantity': currentQuantity + addedQuantity,
        'updatedAt': Timestamp.now(),
      });
    });
  }

  // --- Sale Operations ---

  CollectionReference<Map<String, dynamic>> get _salesCollection =>
      _firestore.collection('sales');

  Stream<List<SaleRecord>> watchSales() {
    return _salesCollection
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => SaleRecord.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> recordSale(SaleRecord sale) async {
    await _firestore.runTransaction((transaction) async {
      // 1. Check & decrease inventory stock
      final itemDocRef = _itemsCollection.doc(sale.itemId);
      final itemSnapshot = await transaction.get(itemDocRef);
      if (!itemSnapshot.exists) {
        throw Exception("Inventory item not found!");
      }

      final currentStock = itemSnapshot.data()?['quantity'] ?? 0;
      if (currentStock < sale.quantity) {
        throw Exception("Insufficient stock! Available: $currentStock");
      }

      // 2. Update the item's stock
      transaction.update(itemDocRef, {
        'quantity': currentStock - sale.quantity,
        'updatedAt': Timestamp.now(),
      });

      // 3. Record the sale transaction
      final saleDocRef = _salesCollection.doc();
      final saleWithId = SaleRecord(
        id: saleDocRef.id,
        itemId: sale.itemId,
        itemName: sale.itemName,
        quantity: sale.quantity,
        buyingPrice: sale.buyingPrice,
        sellingPrice: sale.sellingPrice,
        profit: sale.profit,
        timestamp: sale.timestamp,
      );
      transaction.set(saleDocRef, saleWithId.toMap());
    });
  }

  // Record a sale directly without transaction (for syncing local data to Firebase)
  Future<void> recordSaleDirectly(SaleRecord sale) async {
    final saleDocRef = _salesCollection.doc(sale.id.isNotEmpty ? sale.id : null);
    final saleWithId = SaleRecord(
      id: saleDocRef.id,
      itemId: sale.itemId,
      itemName: sale.itemName,
      quantity: sale.quantity,
      buyingPrice: sale.buyingPrice,
      sellingPrice: sale.sellingPrice,
      profit: sale.profit,
      timestamp: sale.timestamp,
    );
    await saleDocRef.set(saleWithId.toMap());
  }

  Future<void> deleteSaleRecord(String saleId) async {
    await _salesCollection.doc(saleId).delete();
  }

  // --- Work Log (Services) Operations ---

  CollectionReference<Map<String, dynamic>> get _workLogsCollection =>
      _firestore.collection('work_logs');

  Stream<List<WorkLog>> watchWorkLogs() {
    return _workLogsCollection
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WorkLog.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> addWorkLog(WorkLog log) async {
    final docRef = _workLogsCollection.doc();
    final logWithId = WorkLog(
      id: docRef.id,
      description: log.description,
      chargeAmount: log.chargeAmount,
      partsCost: log.partsCost,
      profit: log.profit,
      timestamp: log.timestamp,
    );
    await docRef.set(logWithId.toMap());
  }

  Future<void> updateWorkLog(WorkLog log) async {
    await _workLogsCollection.doc(log.id).update(log.toMap());
  }

  Future<void> deleteWorkLog(String logId) async {
    await _workLogsCollection.doc(logId).delete();
  }
}
