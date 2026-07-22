import 'package:cloud_firestore/cloud_firestore.dart';

class SaleRecord {
  final String id;
  final String itemId;
  final String itemName;
  final int quantity;
  final double buyingPrice;
  final double sellingPrice;
  final double profit;
  final DateTime timestamp;

  SaleRecord({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.buyingPrice,
    required this.sellingPrice,
    required this.profit,
    required this.timestamp,
  });

  // Total revenue for this sale transaction
  double get totalRevenue => sellingPrice * quantity;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'itemId': itemId,
      'itemName': itemName,
      'quantity': quantity,
      'buyingPrice': buyingPrice,
      'sellingPrice': sellingPrice,
      'profit': profit,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory SaleRecord.fromMap(Map<String, dynamic> map, String documentId) {
    return SaleRecord(
      id: documentId,
      itemId: map['itemId'] ?? '',
      itemName: map['itemName'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      buyingPrice: (map['buyingPrice'] as num?)?.toDouble() ?? 0.0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0.0,
      profit: (map['profit'] as num?)?.toDouble() ?? 0.0,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJsonMap() {
    return {
      'id': id,
      'itemId': itemId,
      'itemName': itemName,
      'quantity': quantity,
      'buyingPrice': buyingPrice,
      'sellingPrice': sellingPrice,
      'profit': profit,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory SaleRecord.fromJsonMap(Map<String, dynamic> map) {
    return SaleRecord(
      id: map['id'] ?? '',
      itemId: map['itemId'] ?? '',
      itemName: map['itemName'] ?? '',
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      buyingPrice: (map['buyingPrice'] as num?)?.toDouble() ?? 0.0,
      sellingPrice: (map['sellingPrice'] as num?)?.toDouble() ?? 0.0,
      profit: (map['profit'] as num?)?.toDouble() ?? 0.0,
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
    );
  }
}
