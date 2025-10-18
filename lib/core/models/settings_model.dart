import 'package:cloud_firestore/cloud_firestore.dart';

class SettingsModel {
  final String id;
  final double shippingFee;
  final double taxRate;
  final String currency;
  final DateTime updatedAt;

  SettingsModel({
    required this.id,
    required this.shippingFee,
    required this.taxRate,
    required this.currency,
    required this.updatedAt,
  });

  factory SettingsModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return SettingsModel(
      id: doc.id,
      shippingFee: (data['shippingFee'] ?? 10.0).toDouble(),
      taxRate: (data['taxRate'] ?? 0.1).toDouble(),
      currency: data['currency'] ?? 'PKR',
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'shippingFee': shippingFee,
      'taxRate': taxRate,
      'currency': currency,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  SettingsModel copyWith({
    String? id,
    double? shippingFee,
    double? taxRate,
    String? currency,
    DateTime? updatedAt,
  }) {
    return SettingsModel(
      id: id ?? this.id,
      shippingFee: shippingFee ?? this.shippingFee,
      taxRate: taxRate ?? this.taxRate,
      currency: currency ?? this.currency,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
