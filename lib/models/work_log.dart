import 'package:cloud_firestore/cloud_firestore.dart';

class WorkLog {
  final String id;
  final String description;
  final double chargeAmount;
  final double partsCost;
  final double profit;
  final DateTime timestamp;

  WorkLog({
    required this.id,
    required this.description,
    required this.chargeAmount,
    required this.partsCost,
    required this.profit,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'chargeAmount': chargeAmount,
      'partsCost': partsCost,
      'profit': profit,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }

  factory WorkLog.fromMap(Map<String, dynamic> map, String documentId) {
    double charge = (map['chargeAmount'] as num?)?.toDouble() ?? 0.0;
    double cost = (map['partsCost'] as num?)?.toDouble() ?? 0.0;
    return WorkLog(
      id: documentId,
      description: map['description'] ?? '',
      chargeAmount: charge,
      partsCost: cost,
      profit: (map['profit'] as num?)?.toDouble() ?? (charge - cost),
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJsonMap() {
    return {
      'id': id,
      'description': description,
      'chargeAmount': chargeAmount,
      'partsCost': partsCost,
      'profit': profit,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory WorkLog.fromJsonMap(Map<String, dynamic> map) {
    double charge = (map['chargeAmount'] as num?)?.toDouble() ?? 0.0;
    double cost = (map['partsCost'] as num?)?.toDouble() ?? 0.0;
    return WorkLog(
      id: map['id'] ?? '',
      description: map['description'] ?? '',
      chargeAmount: charge,
      partsCost: cost,
      profit: (map['profit'] as num?)?.toDouble() ?? (charge - cost),
      timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
    );
  }
}
