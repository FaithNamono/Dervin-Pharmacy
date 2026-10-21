// lib/screens/medicines/add_medicine_screen.dart

import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/category.dart';
import '../../models/supplier.dart';
import '../../providers/medicine_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/inventory_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_textfield.dart';
import '../../widgets/searchable_dropdown.dart';
import '../../utils/constants.dart';
import '../../utils/validators.dart';
import '../scan/qr_scanner_screen.dart';

class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key});

  @override
  _AddMedicineScreenState createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  // ── controllers ──────────────────────────────────────────
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _genericNameController = TextEditingController();
  final _unitCostController = TextEditingController();
  final _wholesalePriceController = TextEditingController();
  final _retailPriceController = TextEditingController();
  final _discountController = TextEditingController();
  final _quantityController = TextEditingController();
  final _minStockController = TextEditingController();
  final _unitsPerPackController = TextEditingController();
  final _batchNumberController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _descriptionController = TextEditingController();

  DateTime? _expiryDate;
  Category? _selectedCategory;
  Supplier? _selectedSupplier;
  String _unitType = 'tablet';

  bool _isLoading = false;
  String? _expiryError;

  // ── OCR ──────────────────────────────────────────────────
  final ImagePicker _imagePicker = ImagePicker();
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);
  bool _isScanningImage = false;
  String? _lastOcrText;

  final List<String> _unitTypes = [
    'tablet', 'capsule', 'bottle', 'strip', 'box', 'pack', 'ml', 'g'
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map<String, dynamic> && args['barcode'] != null) {
        _barcodeController.text = args['barcode'].toString();
      }
    });
  }

  Future<void> _loadInitialData() async {
    final provider = Provider.of<MedicineProvider>(context, listen: false);
    await Future.wait([
      provider.loadCategories(),
      provider.loadSuppliers(),
    ]);
  }

  @override
  void dispose() {
    _textRecognizer.close();
    _nameController.dispose();
    _genericNameController.dispose();
    _unitCostController.dispose();
    _wholesalePriceController.dispose();
    _retailPriceController.dispose();
    _discountController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    _unitsPerPackController.dispose();
    _batchNumberController.dispose();
    _barcodeController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // ============================================================
  // ✅ BARCODE CAPTURE
  // ============================================================
  Future<void> _captureBarcode() async {
    // FIXED: removed 'const' to prevent compilation error
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QRScannerScreen(captureOnly: true),
      ),
    );

    if (result is String && result.isNotEmpty) {
      setState(() {
        _barcodeController.text = result;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Barcode captured: $result'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // ============================================================
  // OCR — SCAN MEDICINE BOX
  // ============================================================
  Future<void> _scanMedicineFromImage(ImageSource source) async {
    if (kIsWeb) {
      _showSnack(
        'Image scan is not available on web. Please use the mobile app.',
        Colors.orange,
      );
      return;
    }

    final XFile? image = await _imagePicker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 1800,
    );
    if (image == null) return;

    setState(() => _isScanningImage = true);

    try {
      final inputImage = InputImage.fromFilePath(image.path);
      final RecognizedText recognized =
          await _textRecognizer.processImage(inputImage);
      final rawText = recognized.text;

      if (rawText.trim().isEmpty) {
        _showSnack(
          'No text detected. Try a clearer, well-lit photo.',
          Colors.orange,
        );
        return;
      }

      _lastOcrText = rawText;
      _autoFillFromText(rawText);

      if (mounted) {
        _showOcrReviewDialog();
      }
    } catch (e) {
      _showSnack('Scan failed: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isScanningImage = false);
    }
  }

  void _autoFillFromText(String text) {
    final lines = text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    if (lines.isEmpty) return;

    // 1. NAME
    if (_nameController.text.isEmpty) {
      final nameLine = lines.firstWhere(
        (l) {
          final lower = l.toLowerCase();
          return lower.contains('mg') ||
              lower.contains('tablet') ||
              lower.contains('capsule') ||
              lower.contains('syrup') ||
              lower.contains('suspension');
        },
        orElse: () => lines.first,
      );
      _nameController.text = _cleanName(nameLine);
    }

    // 2. BATCH
    final batchLine = lines.firstWhere(
      (l) {
        final lower = l.toLowerCase();
        return lower.contains('batch') ||
            lower.contains('lot') ||
            lower.contains('b.no') ||
            lower.contains('b. no');
      },
      orElse: () => '',
    );
    if (batchLine.isNotEmpty && _batchNumberController.text.isEmpty) {
      _batchNumberController.text =
          _extractAfterLabel(batchLine, ['batch', 'lot', 'b.no', 'b. no']);
    }

    // 3. EXPIRY
    final expiryLine = lines.firstWhere(
      (l) {
        final lower = l.toLowerCase();
        return lower.contains('exp') ||
            lower.contains('expiry') ||
            lower.contains('use before');
      },
      orElse: () => '',
    );
    if (expiryLine.isNotEmpty && _expiryDate == null) {
      final date = _parseExpiryDate(expiryLine);
      if (date != null) {
        setState(() {
          _expiryDate = date;
          _expiryError = null;
        });
      }
    }

    // 4. BARCODE
    final barcodeMatch = RegExp(r'\b\d{8,13}\b').firstMatch(text);
    if (barcodeMatch != null && _barcodeController.text.isEmpty) {
      _barcodeController.text = barcodeMatch.group(0)!;
    }

    // 5. PRICE
    final priceLine = lines.firstWhere(
      (l) {
        final lower = l.toLowerCase();
        return lower.contains('ugx') ||
            lower.contains('shs') ||
            lower.contains('price') ||
            lower.contains('/=]');
      },
      orElse: () => '',
    );
    if (priceLine.isNotEmpty && _retailPriceController.text.isEmpty) {
      final clean = priceLine.replaceAll(',', '');
      final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(clean);
      if (match != null) {
        final price = double.tryParse(match.group(1) ?? '');
        if (price != null && price > 0) {
          _retailPriceController.text = price.toStringAsFixed(0);
          _wholesalePriceController.text = (price * 0.9).toStringAsFixed(0);
          _unitCostController.text = (price * 0.7).toStringAsFixed(0);
        }
      }
    }

    setState(() {});
  }

  String _cleanName(String line) {
    return line
        .replaceAll(RegExp(r'\d+\s*(x|×)\s*\d+'), '')
        .replaceAll(RegExp(r'UGX.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
  }

  String _extractAfterLabel(String line, List<String> labels) {
    var result = line;
    for (final label in labels) {
      final idx = result.toLowerCase().indexOf(label);
      if (idx != -1) {
        result = result.substring(idx + label.length);
        break;
      }
    }
    return result.replaceAll(RegExp(r'[:\s]+'), ' ').trim();
  }

  DateTime? _parseExpiryDate(String line) {
    final patterns = [
      RegExp(r'(\d{1,2})[/-](\d{4})'),
      RegExp(r'(\d{1,2})[/-](\d{2})\b'),
      RegExp(r'(\d{4})[/-](\d{1,2})'),
      RegExp(r'(\d{1,2})[/-](\d{1,2})[/-](\d{4})'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(line);
      if (match != null) {
        try {
          if (match.groupCount == 3) {
            final d = int.parse(match.group(1)!);
            final m = int.parse(match.group(2)!);
            final y = int.parse(match.group(3)!);
            return DateTime(y, m, d);
          } else {
            final a = int.parse(match.group(1)!);
            final b = int.parse(match.group(2)!);
            if (a > 1000) return DateTime(a, b, 1);
            final year = b < 100 ? 2000 + b : b;
            return DateTime(year, a, 1);
          }
        } catch (_) {}
      }
    }
    return null;
  }

  void _showOcrReviewDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text('Scan Complete'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please review the auto-filled fields below before saving.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(maxHeight: 180),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _lastOcrText ?? '',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('REVIEW'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String msg, [Color color = Colors.orange]) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  // ============================================================
  // DATE + VALIDATION
  // ============================================================
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _expiryError = null;
      });
    }
  }

  String? _validateExpiryDate() {
    if (_expiryDate == null) return 'Please select expiry date';
    final today = DateTime.now();
    final todayMidnight = DateTime(today.year, today.month, today.day);
    if (_expiryDate!.isBefore(todayMidnight)) {
      return 'Expiry date cannot be in the past';
    }
    return null;
  }

  double _calculateProfitMargin() {
    final unitCost = double.tryParse(_unitCostController.text) ?? 0;
    final retailPrice = double.tryParse(_retailPriceController.text) ?? 0;
    if (unitCost == 0) return 0;
    return ((retailPrice - unitCost) / unitCost * 100).roundToDouble();
  }

  // ============================================================
  // SUBMIT
  // ============================================================
  Future<void> _handleSubmit() async {
    setState(() => _expiryError = null);

    if (!_formKey.currentState!.validate()) return;

    final expiryValidation = _validateExpiryDate();
    if (expiryValidation != null) {
      setState(() => _expiryError = expiryValidation);
      _showSnack('❌ $expiryValidation', Colors.red);
      return;
    }

    if (_selectedCategory == null) {
      _showSnack('Please select a category', Colors.red);
      return;
    }
    if (_selectedSupplier == null) {
      _showSnack('Please select a supplier', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    final quantityToAdd = int.parse(_quantityController.text);
    final unitCost = double.parse(_unitCostController.text);

    final medicineData = {
      'name': _nameController.text.trim(),
      'generic_name': _genericNameController.text.trim(),
      'category': _selectedCategory!.id,
      'supplier': _selectedSupplier!.id,
      'unit_cost': unitCost,
      'wholesale_price': double.parse(_wholesalePriceController.text),
      'retail_price': double.parse(_retailPriceController.text),
      'discount_percentage': double.parse(
        _discountController.text.isEmpty ? '0' : _discountController.text,
      ),
      'quantity': quantityToAdd,
      'min_stock_level': int.parse(_minStockController.text),
      'unit_type': _unitType,
      'units_per_pack': int.parse(
        _unitsPerPackController.text.isEmpty ? '1' : _unitsPerPackController.text,
      ),
      'barcode': _barcodeController.text.trim(),
      'expiry_date': _expiryDate!.toIso8601String().split('T')[0],
      'batch_number': _batchNumberController.text.trim(),
      'description': _descriptionController.text.trim(),
    };

    final provider = Provider.of<MedicineProvider>(context, listen: false);
    final success = await provider.addMedicine(medicineData);

    if (success && mounted) {
      final inventoryProvider =
          Provider.of<InventoryProvider>(context, listen: false);

      final createdMedicine = provider.medicines.isNotEmpty
          ? provider.medicines.firstWhere(
              (m) => m.name == medicineData['name'],
              orElse: () => provider.medicines.first,
            )
          : null;

      if (createdMedicine != null) {
        await inventoryProvider.recordRestock(
          [
            {
              'medicine_id': createdMedicine.id,
              'quantity': quantityToAdd,
              'unit_cost': unitCost,
            }
          ],
          notes: 'Initial stock when medicine was added',
          reference: 'ADD-MED-${createdMedicine.id}',
        );
      }
    }

    setState(() => _isLoading = false);

    if (success && mounted) {
      _showSnack('✅ Medicine added & stock recorded in history', Colors.green);
      _clearForm();
      _showSuccessDialog();
    } else {
      _showSnack(provider.error ?? 'Failed to add medicine', Colors.red);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _genericNameController.clear();
    _unitCostController.clear();
    _wholesalePriceController.clear();
    _retailPriceController.clear();
    _discountController.clear();
    _quantityController.clear();
    _minStockController.clear();
    _unitsPerPackController.clear();
    _batchNumberController.clear();
    _barcodeController.clear();
    _descriptionController.clear();
    setState(() {
      _expiryDate = null;
      _selectedCategory = null;
      _selectedSupplier = null;
      _unitType = 'tablet';
      _expiryError = null;
      _lastOcrText = null;
    });
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              const Text('Success!'),
            ],
          ),
          content: const Text(
            'Medicine has been added successfully.\n\nWould you like to add another medicine?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: const Text('Go Back'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ready to add another medicine'),
                    backgroundColor: Colors.blue,
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryGreen,
              ),
              child: const Text('Add Another'),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final canAdd = authProvider.currentUser?.isAdmin ?? false;

    if (!canAdd) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Medicine')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.block, size: 80, color: Colors.red.shade300),
              const SizedBox(height: 16),
              Text(
                'You do not have permission to add medicines',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Medicine'),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            tooltip: 'Go to Home',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Consumer<MedicineProvider>(
          builder: (context, provider, child) {
            return Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildOcrCard(),
                  const SizedBox(height: 16),

                  // ── Basic Information ─────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Basic Information',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _nameController,
                            label: 'Medicine Name *',
                            prefixIcon: Icons.medical_services,
                            validator: Validators.required,
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _genericNameController,
                            label: 'Generic Name',
                            prefixIcon: Icons.science,
                          ),
                          const SizedBox(height: 16),
                          SearchableDropdown<Category>(
                            items: provider.categories,
                            selectedItem: _selectedCategory,
                            label: 'Category',
                            hint: 'Search for a category...',
                            prefixIcon: Icons.category,
                            displayName: (c) => c.name,
                            validator: (v) =>
                                v == null ? 'Please select a category' : null,
                            onChanged: (c) =>
                                setState(() => _selectedCategory = c),
                            isLoading: provider.isLoading,
                          ),
                          const SizedBox(height: 16),
                          SearchableDropdown<Supplier>(
                            items: provider.suppliers,
                            selectedItem: _selectedSupplier,
                            label: 'Supplier',
                            hint: 'Search for a supplier...',
                            prefixIcon: Icons.business,
                            displayName: (s) => s.name,
                            validator: (v) =>
                                v == null ? 'Please select a supplier' : null,
                            onChanged: (s) =>
                                setState(() => _selectedSupplier = s),
                            isLoading: provider.isLoading,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Pricing & Stock ───────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pricing & Stock',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _unitCostController,
                            label: 'Unit Cost (UGX) *',
                            prefixIcon: Icons.shopping_cart,
                            keyboardType: TextInputType.number,
                            validator: Validators.positiveNumber,
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _wholesalePriceController,
                            label: 'Wholesale Price (UGX) *',
                            prefixIcon: Icons.business,
                            keyboardType: TextInputType.number,
                            validator: Validators.positiveNumber,
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _retailPriceController,
                            label: 'Retail Price (UGX) *',
                            prefixIcon: Icons.attach_money,
                            keyboardType: TextInputType.number,
                            validator: Validators.positiveNumber,
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _discountController,
                            label: 'Default Discount (%)',
                            prefixIcon: Icons.percent,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                flex: 2,
                                child: CustomTextField(
                                  controller: _quantityController,
                                  label: 'Quantity *',
                                  prefixIcon: Icons.inventory,
                                  keyboardType: TextInputType.number,
                                  validator: Validators.integer,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  value: _unitType,
                                  isExpanded: true,
                                  decoration: InputDecoration(
                                    labelText: 'Unit Type',
                                    labelStyle: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade700,
                                    ),
                                    prefixIcon:
                                        const Icon(Icons.science, size: 20),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                    isDense: true,
                                  ),
                                  items: _unitTypes.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(
                                        type[0].toUpperCase() +
                                            type.substring(1),
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (value) =>
                                      setState(() => _unitType = value!),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _unitsPerPackController,
                            label: 'Units per Pack/Strip',
                            prefixIcon: Icons.inventory_2,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 12),
                          CustomTextField(
                            controller: _minStockController,
                            label: 'Minimum Stock Level *',
                            prefixIcon: Icons.warning,
                            keyboardType: TextInputType.number,
                            validator: Validators.integer,
                          ),
                          if (_unitCostController.text.isNotEmpty &&
                              _retailPriceController.text.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.veryLightGreen,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Profit Margin:',
                                      style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w500)),
                                  Text(
                                    '${_calculateProfitMargin()}%',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.bold,
                                      color: _calculateProfitMargin() > 20
                                          ? Colors.green
                                          : _calculateProfitMargin() > 10
                                              ? Colors.orange
                                              : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Expiry & Batch ────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Expiry & Batch',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: _selectDate,
                            child: InputDecorator(
                              decoration: InputDecoration(
                                labelText: 'Expiry Date *',
                                prefixIcon: const Icon(Icons.calendar_today),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                errorText: _expiryError,
                              ),
                              child: Text(
                                _expiryDate == null
                                    ? 'Select Date'
                                    : '${_expiryDate!.day}/${_expiryDate!.month}/${_expiryDate!.year}',
                                style: GoogleFonts.poppins(
                                  color: _expiryError != null
                                      ? Colors.red
                                      : null,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _batchNumberController,
                            label: 'Batch Number',
                            prefixIcon: Icons.qr_code,
                          ),
                          const SizedBox(height: 16),

                          // ✅ BARCODE FIELD WITH CAPTURE BUTTON
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: CustomTextField(
                                  controller: _barcodeController,
                                  label: 'Barcode/QR Code *',
                                  prefixIcon: Icons.qr_code,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                height: 56,
                                width: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.primaryGreen,
                                    width: 1.5,
                                  ),
                                ),
                                child: IconButton(
                                  onPressed: _captureBarcode,
                                  icon: const Icon(Icons.qr_code_scanner),
                                  color: AppColors.primaryGreen,
                                  iconSize: 28,
                                  tooltip: 'Scan barcode from medicine box',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(Icons.info_outline,
                                  size: 14, color: Colors.grey.shade600),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Tap the scan icon to capture the barcode from the medicine box',
                                  style: GoogleFonts.poppins(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ── Description ───────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Additional Information',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 16),
                          CustomTextField(
                            controller: _descriptionController,
                            label: 'Description',
                            prefixIcon: Icons.description,
                            maxLines: 3,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'ADD MEDICINE',
                    onPressed: _handleSubmit,
                    isLoading: _isLoading,
                    isFullWidth: true,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ============================================================
  // OCR CARD WIDGET
  // ============================================================
  Widget _buildOcrCard() {
    return Card(
      color: AppColors.veryLightGreen,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _isScanningImage
                    ? const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.document_scanner,
                        size: 28, color: AppColors.primaryGreen),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isScanningImage
                            ? 'Scanning image...'
                            : 'Scan Medicine Box',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                      Text(
                        'Take a photo of the box to auto-fill details',
                        style: GoogleFonts.poppins(
                            fontSize: 11, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isScanningImage || kIsWeb
                        ? null
                        : () =>
                            _scanMedicineFromImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt, size: 18),
                    label: const Text('Camera'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: const BorderSide(color: AppColors.primaryGreen),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isScanningImage || kIsWeb
                        ? null
                        : () =>
                            _scanMedicineFromImage(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library, size: 18),
                    label: const Text('Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: const BorderSide(color: AppColors.primaryGreen),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
            if (kIsWeb)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '⚠️ Image scanning works on mobile only.',
                  style: GoogleFonts.poppins(
                      fontSize: 11, color: Colors.orange.shade700),
                ),
              ),
          ],
        ),
      ),
    );
  }
}