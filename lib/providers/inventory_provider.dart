// lib/providers/inventory_provider.dart

import 'package:flutter/material.dart';
import '../models/inventory_history.dart';
import '../services/api_service.dart';
import 'dart:convert';

class InventoryProvider extends ChangeNotifier {
  final ApiService _apiService;
  
  List<InventoryHistory> _history = [];
  bool _isLoading = false;
  String? _error;
  
  // Summary data
  int _totalMedicines = 0;
  double _totalValue = 0;
  double _totalRestockValue = 0;
  double _totalSaleValue = 0;
  
  InventoryProvider(this._apiService);

  List<InventoryHistory> get history => _history;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  int get totalMedicines => _totalMedicines;
  double get totalValue => _totalValue;
  double get totalRestockValue => _totalRestockValue;
  double get totalSaleValue => _totalSaleValue;

  Future<void> loadInventoryHistory() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/stock/history/');
      
      if (response['success'] == true) {
        final data = response['data'];
        if (data is List) {
          _history = data.map((json) => InventoryHistory.fromJson(json)).toList();
        }
      } else {
        _error = response['error'];
      }
    } catch (e) {
      _error = e.toString();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadInventorySummary() async {
    try {
      final response = await _apiService.get('/api/stock/history/summary/');
      
      if (response['success'] == true) {
        final data = response['data'] as Map<String, dynamic>;
        _totalMedicines = data['total_medicines'] ?? 0;
        _totalValue = data['total_value']?.toDouble() ?? 0;
        _totalRestockValue = data['total_restock_value']?.toDouble() ?? 0;
        _totalSaleValue = data['total_sale_value']?.toDouble() ?? 0;
        notifyListeners();
      }
    } catch (e) {
      print('Error loading summary: $e');
    }
  }
}