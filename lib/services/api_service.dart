// lib/services/api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'storage_service.dart';
import 'package:http_parser/http_parser.dart';
import 'dart:typed_data';  

class ApiService {
  final StorageService _storageService;

  // FOR FLUTTER WEB + DJANGO
  static const String baseUrl = 'https://dervin-pharmacy-api.onrender.com';

  ApiService(this._storageService);

  // =====================================================
  // CORE REQUEST METHODS
  // =====================================================

  Future<Map<String, dynamic>> get(String endpoint) async {
    try {
      final token = await _storageService.getToken();

      final response = await http.get(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      );

      return _handleResponse(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final token = await _storageService.getToken();

      final response = await http.post(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
        body: jsonEncode(data),
      );

      return _handleResponse(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final token = await _storageService.getToken();

      final response = await http.put(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
        body: jsonEncode(data),
      );

      return _handleResponse(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  Future<Map<String, dynamic>> delete(String endpoint) async {
    try {
      final token = await _storageService.getToken();

      final response = await http.delete(
        Uri.parse('$baseUrl$endpoint'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      );

      return _handleResponse(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  // =====================================================
  // RESPONSE HANDLER
  // =====================================================

  Map<String, dynamic> _handleResponse(http.Response response) {
    print('STATUS CODE: ${response.statusCode}');
    print('RESPONSE BODY: ${response.body}');

    if (response.body.isEmpty) {
      final isSuccess = response.statusCode >= 200 && response.statusCode < 300;
      return {
        'success': isSuccess,
        'data': null,
        if (!isSuccess) 'error': 'Empty response from server',
        'statusCode': response.statusCode,
      };
    }

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'error': 'Invalid JSON response: $e',
        'statusCode': response.statusCode,
      };
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return {
        'success': true,
        'data': data,
        'statusCode': response.statusCode,
      };
    }

    String errorMessage = 'Something went wrong';

    if (data is Map<String, dynamic>) {
      if (data.containsKey('detail')) {
        errorMessage = data['detail'].toString();
      } else if (data.containsKey('error')) {
        errorMessage = data['error'].toString();
      } else if (data.containsKey('message')) {
        errorMessage = data['message'].toString();
      } else if (data.containsKey('non_field_errors')) {
        errorMessage = data['non_field_errors'].toString();
      } else {
        final firstKey = data.keys.firstWhere(
          (k) => data[k] is List && data[k].isNotEmpty,
          orElse: () => '',
        );
        if (firstKey.isNotEmpty) {
          errorMessage = '$firstKey: ${data[firstKey][0]}';
        } else {
          errorMessage = data.toString();
        }
      }
    } else if (data is String) {
      errorMessage = data;
    }

    return {
      'success': false,
      'data': data,
      'error': errorMessage,
      'statusCode': response.statusCode,
    };
  }

  Map<String, dynamic> _networkError(Object e) {
    return {
      'success': false,
      'data': null,
      'error': 'Network error: $e',
      'statusCode': null,
    };
  }

  // =====================================================
  // AUTH
  // =====================================================

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    return await post(
      '/api/auth/login/',
      {
        'username': username,
        'password': password,
      },
    );
  }

  Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/auth/register/', data);
  }

  Future<Map<String, dynamic>> getCurrentUser() async {
    return await get('/api/auth/current-user/');
  }

  Future<Map<String, dynamic>> updatePassword(
    int userId,
    String currentPassword,
    String newPassword,
  ) async {
    return await post('/api/auth/change-password/', {
      'current_password': currentPassword,
      'new_password': newPassword,
      'confirm_password': newPassword,
    });
  }

  // =====================================================
  // MEDICINES
  // =====================================================

  Future<Map<String, dynamic>> getMedicines({
    Map<String, dynamic>? params,
  }) async {
    String endpoint = '/api/medicines/';

    if (params != null && params.isNotEmpty) {
      final queryString = Uri(
        queryParameters: params.map(
          (k, v) => MapEntry(k, v.toString()),
        ),
      ).query;

      endpoint = '$endpoint?$queryString';
    }

    return await get(endpoint);
  }

  Future<Map<String, dynamic>> getMedicine(int id) async {
    return await get('/api/medicines/$id/');
  }

  Future<Map<String, dynamic>> createMedicine(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/medicines/', data);
  }

  Future<Map<String, dynamic>> updateMedicine(
    int id,
    Map<String, dynamic> data,
  ) async {
    return await put('/api/medicines/$id/', data);
  }

  Future<Map<String, dynamic>> deleteMedicine(int id) async {
    return await delete('/api/medicines/$id/');
  }

  Future<Map<String, dynamic>> getLowStockMedicines() async {
    return await get('/api/medicines/low-stock/');
  }

  Future<Map<String, dynamic>> getExpiringMedicines() async {
    return await get('/api/medicines/expiring/');
  }

  Future<Map<String, dynamic>> getExpiredMedicines() async {
    return await get('/api/medicines/expired/');
  }

  Future<Map<String, dynamic>> getCategories() async {
    return await get('/api/medicines/categories/');
  }

  Future<Map<String, dynamic>> getSuppliers() async {
    return await get('/api/medicines/suppliers/');
  }

  // =====================================================
  // SALES
  // =====================================================

  Future<Map<String, dynamic>> getSales({
    Map<String, dynamic>? params,
  }) async {
    String endpoint = '/api/sales/';

    if (params != null && params.isNotEmpty) {
      final queryString = Uri(
        queryParameters: params.map(
          (k, v) => MapEntry(k, v.toString()),
        ),
      ).query;

      endpoint = '$endpoint?$queryString';
    }

    return await get(endpoint);
  }

  Future<Map<String, dynamic>> getSale(int id) async {
    return await get('/api/sales/$id/');
  }

  Future<Map<String, dynamic>> createSale(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/sales/', data);
  }

  Future<Map<String, dynamic>> getDailySales() async {
    return await get('/api/sales/daily/');
  }

  Future<Map<String, dynamic>> getSalesByDateRange(
    String startDate,
    String endDate,
  ) async {
    return await get(
      '/api/reports/sales/?start=$startDate&end=$endDate',
    );
  }

  Future<Map<String, dynamic>> getSaleItems(String saleId) async {
    try {
      final token = await _storageService.getToken();
      
      final response = await http.get(
        Uri.parse('$baseUrl/api/sales/items/$saleId/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      );
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'data': jsonDecode(response.body),
        };
      } else {
        return {
          'success': false,
          'error': 'Failed to get sale items: ${response.statusCode}',
        };
      }
    } catch (e) {
      print('Get Sale Items Error: $e');
      return {
        'success': false,
        'error': 'Failed to get sale items: $e',
      };
    }
  }

  // ✅ NEW: Get sale by sale_id (for detail view)
  Future<Map<String, dynamic>> getSaleById(String saleId) async {
    try {
      final token = await _storageService.getToken();
      
      final response = await http.get(
        Uri.parse('$baseUrl/api/sales/by-id/$saleId/'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      );

      print('📋 GET SALE BY ID RESPONSE: ${response.statusCode}');
      print('📋 GET SALE BY ID BODY: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      print('📋 GET SALE BY ID ERROR: $e');
      return _networkError(e);
    }
  }

  // ✅ NEW: Delete sale with stock return
  Future<Map<String, dynamic>> deleteSale(String saleId, {bool returnStock = true}) async {
    try {
      final token = await _storageService.getToken();
      
      final response = await http.delete(
        Uri.parse('$baseUrl/api/sales/$saleId/delete/?return_stock=$returnStock'),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'Token $token',
        },
      );

      print('🗑️ DELETE SALE RESPONSE: ${response.statusCode}');
      print('🗑️ DELETE SALE BODY: ${response.body}');

      return _handleResponse(response);
    } catch (e) {
      print('🗑️ DELETE SALE ERROR: $e');
      return _networkError(e);
    }
  }

  // =====================================================
  // REPORTS
  // =====================================================

  Future<Map<String, dynamic>> getDashboardSummary() async {
    return await get('/api/reports/dashboard/');
  }

  Future<Map<String, dynamic>> getSalesReport({
    String? startDate,
    String? endDate,
  }) async {
    return await get(
      '/api/reports/sales/?start=${startDate ?? ""}&end=${endDate ?? ""}',
    );
  }

  Future<Map<String, dynamic>> getInventoryReport() async {
    return await get('/api/reports/inventory/');
  }

  Future<Map<String, dynamic>> getStaffReport() async {
    return await get('/api/reports/staff/');
  }

  Future<Map<String, dynamic>> getDailySalesReport() async {
    return await get('/api/reports/daily-sales/');
  }

  Future<Map<String, dynamic>> getLowStockReport() async {
    return await get('/api/reports/low-stock/');
  }

  Future<Map<String, dynamic>> getExpiredReport() async {
    return await get('/api/reports/expired/');
  }

  // =====================================================
  // EXPENSES
  // =====================================================

  Future<Map<String, dynamic>> getExpenses() async {
    return await get('/api/expenses/');
  }

  Future<Map<String, dynamic>> getExpenseCategories() async {
    return await get('/api/expenses/categories/');
  }

  Future<Map<String, dynamic>> createExpense(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/expenses/', data);
  }

  // =====================================================
  // CREDIT
  // =====================================================

  Future<Map<String, dynamic>> getCustomers() async {
    return await get('/api/credit/customers/');
  }

  Future<Map<String, dynamic>> createCustomer(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/credit/customers/', data);
  }

  Future<Map<String, dynamic>> getCreditSales() async {
    return await get('/api/credit/sales/');
  }

  Future<Map<String, dynamic>> createCreditSale(
    Map<String, dynamic> data,
  ) async {
    print('📤 API SERVICE - SENDING TO /api/credit/sales/');
    print('📤 REQUEST BODY: $data');
    print('📤 TOTAL_AMOUNT: ${data['total_amount']}');
    
    final response = await post('/api/credit/sales/', data);
    
    print('📥 API SERVICE - RESPONSE STATUS: ${response['statusCode']}');
    print('📥 API SERVICE - RESPONSE BODY: ${response['data']}');
    
    return response;
  }

  // =====================================================
  // PRESCRIPTIONS
  // =====================================================

  Future<Map<String, dynamic>> getPrescriptions() async {
    return await get('/api/prescriptions/');
  }

  Future<Map<String, dynamic>> createPrescription(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/prescriptions/', data);
  }

  Future<Map<String, dynamic>> postFile(String endpoint, String filePath) async {
    try {
      final token = await _storageService.getToken();
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));
      
      request.headers['Authorization'] = 'Token $token';
      request.files.add(await http.MultipartFile.fromPath('image', filePath));
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return _handleResponse(response);
    } catch (e) {
      return _networkError(e);
    }
  }

  Future<Map<String, dynamic>> postWithImage(
    String endpoint, 
    Map<String, dynamic> data, 
    Uint8List imageBytes,
    String imageFieldName
  ) async {
    try {
      final token = await _storageService.getToken();
      
      var request = http.MultipartRequest('POST', Uri.parse('$baseUrl$endpoint'));
      
      request.headers['Authorization'] = 'Token $token';
      
      data.forEach((key, value) {
        if (value != null) {
          if (key == 'items') {
            request.fields[key] = jsonEncode(value);
          } else {
            request.fields[key] = value.toString();
          }
        }
      });
      
      request.files.add(http.MultipartFile.fromBytes(
        imageFieldName,
        imageBytes,
        filename: 'prescription_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: MediaType('image', 'jpeg'),
      ));
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      print('📸 IMAGE UPLOAD RESPONSE: ${response.statusCode}');
      print('📸 IMAGE UPLOAD BODY: ${response.body}');
      
      return _handleResponse(response);
    } catch (e) {
      print('📸 IMAGE UPLOAD ERROR: $e');
      return _networkError(e);
    }
  }

  // =====================================================
  // STOCK
  // =====================================================

  Future<Map<String, dynamic>> getStockCounts() async {
    return await get('/api/stock/counts/');
  }

  Future<Map<String, dynamic>> createStockCount(
    Map<String, dynamic> data,
  ) async {
    return await post('/api/stock/counts/', data);
  }

  Future<Map<String, dynamic>> submitStockCount(
    int id,
    Map<String, dynamic> data,
  ) async {
    return await post(
      '/api/stock/counts/$id/submit/',
      data,
    );
  }
}