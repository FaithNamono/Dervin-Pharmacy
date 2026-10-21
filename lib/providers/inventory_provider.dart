// lib/providers/inventory_provider.dart

import 'package:flutter/material.dart';
import '../models/inventory_history.dart';
import '../services/api_service.dart';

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
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.get('/api/stock/history/');
      
      if (response['success'] == true) {
        final data = response['data'];
        if (data is List) {
          _history = data.map((json) => InventoryHistory.fromJson(json)).toList();
        } else if (data is Map<String, dynamic> && data['results'] is List) {
          // Handle pagination
          _history = (data['results'] as List)
              .map((json) => InventoryHistory.fromJson(json))
              .toList();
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
        _totalValue = (data['total_value'] ?? 0).toDouble();
        _totalRestockValue = (data['total_restock_value'] ?? 0).toDouble();
        _totalSaleValue = (data['total_sale_value'] ?? 0).toDouble();
        notifyListeners();
      }
    } catch (e) {
      print('Error loading summary: $e');
    }
  }

  /// Record a restock through the backend (updates medicine + creates history)
  Future<bool> recordRestock(
    List<Map<String, dynamic>> items, {
    String notes = '',
    String reference = '',
  }) async {
    try {
      final response = await _apiService.post('/api/stock/record-restock/', {
        'items': items,
        'notes': notes,
        if (reference.isNotEmpty) 'reference': reference,
      });
      
      if (response['success'] == true) {
        await loadInventoryHistory();
        await loadInventorySummary();
        return true;
      }
      
      _error = response['error']?.toString();
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Record a sale through the backend (updates medicine + creates history)
  Future<bool> recordSale(
    List<Map<String, dynamic>> items, {
    String saleId = '',
    String notes = '',
  }) async {
    try {
      final response = await _apiService.post('/api/stock/record-sale/', {
        'items': items,
        'sale_id': saleId,
        'notes': notes,
      });
      
      if (response['success'] == true) {
        await loadInventoryHistory();
        await loadInventorySummary();
        return true;
      }
      
      _error = response['error']?.toString();
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}