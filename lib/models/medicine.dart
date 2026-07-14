// lib/models/medicine.dart

import 'package:flutter/material.dart';  // ✅ ADD THIS IMPORT

class Medicine {
  final int id;
  final String name;
  final String genericName;
  final int? categoryId;
  final String? categoryName;
  final int? supplierId;
  final String? supplierName;
  
  // Pricing fields
  final double unitCost;
  final double wholesalePrice;
  final double retailPrice;
  final double discountPercentage;
  
  // Stock fields
  final int quantity;
  final int minStockLevel;
  final String unitType;
  final int unitsPerPack;
  
  // Expiry and tracking
  final String batchNumber;
  final String barcode;
  final String description;
  final DateTime expiryDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  Medicine({
    required this.id,
    required this.name,
    required this.genericName,
    this.categoryId,
    this.categoryName,
    this.supplierId,
    this.supplierName,
    required this.unitCost,
    required this.wholesalePrice,
    required this.retailPrice,
    required this.discountPercentage,
    required this.quantity,
    required this.minStockLevel,
    required this.unitType,
    required this.unitsPerPack,
    required this.batchNumber,
    required this.barcode,
    required this.description,
    required this.expiryDate,
    required this.createdAt,
    required this.updatedAt,
  });

  // Computed properties
  bool get isLowStock => quantity <= minStockLevel;
  
  bool get isExpired => expiryDate.isBefore(DateTime.now());
  
  bool get isNearingExpiry {
    final daysUntilExpiry = expiryDate.difference(DateTime.now()).inDays;
    return daysUntilExpiry <= 30 && daysUntilExpiry > 0;
  }
  
  int get daysUntilExpiry => expiryDate.difference(DateTime.now()).inDays;
  
  double get totalCost => quantity * unitCost;
  
  double get totalRetailValue => quantity * retailPrice;
  
  double get totalWholesaleValue => quantity * wholesalePrice;
  
  double get profitMargin {
    if (unitCost > 0) {
      return ((retailPrice - unitCost) / unitCost) * 100;
    }
    return 0;
  }

  // Stock status getters
  Color get stockStatusColor {
    if (isLowStock) return Colors.orange;
    return Colors.green;
  }

  String get stockStatus {
    if (isLowStock) return 'Low Stock';
    return 'In Stock';
  }

  Color get expiryStatusColor {
    if (isExpired) return Colors.red;
    if (isNearingExpiry) return Colors.orange;
    return Colors.green;
  }

  String get expiryStatus {
    if (isExpired) return 'Expired';
    if (isNearingExpiry) return 'Expiring Soon';
    return 'Valid';
  }

  // Convert from JSON
  factory Medicine.fromJson(Map<String, dynamic> json) {
    return Medicine(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      genericName: json['generic_name'] ?? '',
      categoryId: json['category'],
      categoryName: json['category_name'],
      supplierId: json['supplier'],
      supplierName: json['supplier_name'],
      unitCost: _parseDouble(json['unit_cost']),
      wholesalePrice: _parseDouble(json['wholesale_price']),
      retailPrice: _parseDouble(json['retail_price']),
      discountPercentage: _parseDouble(json['discount_percentage']),
      quantity: _parseInt(json['quantity']),
      minStockLevel: _parseInt(json['min_stock_level']),
      unitType: json['unit_type'] ?? 'tablet',
      unitsPerPack: _parseInt(json['units_per_pack']),
      batchNumber: json['batch_number'] ?? '',
      barcode: json['barcode'] ?? '',
      description: json['description'] ?? '',
      expiryDate: DateTime.parse(json['expiry_date']),
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  // Convert to JSON for API
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'generic_name': genericName,
      'category': categoryId,
      'supplier': supplierId,
      'unit_cost': unitCost,
      'wholesale_price': wholesalePrice,
      'retail_price': retailPrice,
      'discount_percentage': discountPercentage,
      'quantity': quantity,
      'min_stock_level': minStockLevel,
      'unit_type': unitType,
      'units_per_pack': unitsPerPack,
      'batch_number': batchNumber,
      'barcode': barcode,
      'description': description,
      'expiry_date': expiryDate.toIso8601String().split('T')[0],
    };
  }

  // Copy with updates
  Medicine copyWith({
    int? id,
    String? name,
    String? genericName,
    int? categoryId,
    String? categoryName,
    int? supplierId,
    String? supplierName,
    double? unitCost,
    double? wholesalePrice,
    double? retailPrice,
    double? discountPercentage,
    int? quantity,
    int? minStockLevel,
    String? unitType,
    int? unitsPerPack,
    String? batchNumber,
    String? barcode,
    String? description,
    DateTime? expiryDate,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      genericName: genericName ?? this.genericName,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      unitCost: unitCost ?? this.unitCost,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      retailPrice: retailPrice ?? this.retailPrice,
      discountPercentage: discountPercentage ?? this.discountPercentage,
      quantity: quantity ?? this.quantity,
      minStockLevel: minStockLevel ?? this.minStockLevel,
      unitType: unitType ?? this.unitType,
      unitsPerPack: unitsPerPack ?? this.unitsPerPack,
      batchNumber: batchNumber ?? this.batchNumber,
      barcode: barcode ?? this.barcode,
      description: description ?? this.description,
      expiryDate: expiryDate ?? this.expiryDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}