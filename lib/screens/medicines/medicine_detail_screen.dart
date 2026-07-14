// lib/screens/medicines/medicine_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../providers/medicine_provider.dart';
import '../../models/medicine.dart';
import '../../utils/constants.dart';

class MedicineDetailScreen extends StatefulWidget {
  final int medicineId;

  const MedicineDetailScreen({
    super.key,
    required this.medicineId,
  });

  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  Medicine? _medicine;
  bool _isLoading = true;
  bool _isEditing = false;
  bool _isSaving = false;
  
  // Controllers for editing
  late TextEditingController _nameController;
  late TextEditingController _genericNameController;
  late TextEditingController _retailPriceController;
  late TextEditingController _wholesalePriceController;
  late TextEditingController _unitCostController;
  late TextEditingController _discountPercentageController;
  late TextEditingController _quantityController;
  late TextEditingController _minStockController;
  late TextEditingController _batchNumberController;
  late TextEditingController _expiryDateController;
  late TextEditingController _barcodeController;
  late TextEditingController _unitTypeController;
  late TextEditingController _unitsPerPackController;
  late TextEditingController _descriptionController;

  // Store original values for cancel
  Map<String, dynamic>? _originalValues;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadMedicine();
  }

  Future<void> _loadMedicine() async {
    setState(() => _isLoading = true);
    
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    
    final medicine = await medicineProvider.getMedicineById(widget.medicineId);
    
    if (medicine != null) {
      setState(() {
        _medicine = medicine;
        _isLoading = false;
        _populateControllers(medicine);
        _saveOriginalValues();
      });
    } else {
      setState(() {
        _medicine = null;
        _isLoading = false;
      });
    }
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _genericNameController = TextEditingController();
    _retailPriceController = TextEditingController();
    _wholesalePriceController = TextEditingController();
    _unitCostController = TextEditingController();
    _discountPercentageController = TextEditingController();
    _quantityController = TextEditingController();
    _minStockController = TextEditingController();
    _batchNumberController = TextEditingController();
    _expiryDateController = TextEditingController();
    _barcodeController = TextEditingController();
    _unitTypeController = TextEditingController();
    _unitsPerPackController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  void _populateControllers(Medicine medicine) {
    _nameController.text = medicine.name;
    _genericNameController.text = medicine.genericName;
    _retailPriceController.text = medicine.retailPrice.toString();
    _wholesalePriceController.text = medicine.wholesalePrice.toString();
    _unitCostController.text = medicine.unitCost.toString();
    _discountPercentageController.text = medicine.discountPercentage.toString();
    _quantityController.text = medicine.quantity.toString();
    _minStockController.text = medicine.minStockLevel.toString();
    _batchNumberController.text = medicine.batchNumber;
    _expiryDateController.text = DateFormat('yyyy-MM-dd').format(medicine.expiryDate);
    _barcodeController.text = medicine.barcode;
    _unitTypeController.text = medicine.unitType;
    _unitsPerPackController.text = medicine.unitsPerPack.toString();
    _descriptionController.text = medicine.description;
  }

  void _saveOriginalValues() {
    if (_medicine == null) return;
    _originalValues = {
      'name': _medicine!.name,
      'genericName': _medicine!.genericName,
      'retailPrice': _medicine!.retailPrice,
      'wholesalePrice': _medicine!.wholesalePrice,
      'unitCost': _medicine!.unitCost,
      'discountPercentage': _medicine!.discountPercentage,
      'quantity': _medicine!.quantity,
      'minStockLevel': _medicine!.minStockLevel,
      'batchNumber': _medicine!.batchNumber,
      'expiryDate': _medicine!.expiryDate,
      'barcode': _medicine!.barcode,
      'unitType': _medicine!.unitType,
      'unitsPerPack': _medicine!.unitsPerPack,
      'description': _medicine!.description,
    };
  }

  void _cancelEditing() {
    if (_originalValues != null) {
      _nameController.text = _originalValues!['name'] ?? '';
      _genericNameController.text = _originalValues!['genericName'] ?? '';
      _retailPriceController.text = _originalValues!['retailPrice']?.toString() ?? '0';
      _wholesalePriceController.text = _originalValues!['wholesalePrice']?.toString() ?? '0';
      _unitCostController.text = _originalValues!['unitCost']?.toString() ?? '0';
      _discountPercentageController.text = _originalValues!['discountPercentage']?.toString() ?? '0';
      _quantityController.text = _originalValues!['quantity']?.toString() ?? '0';
      _minStockController.text = _originalValues!['minStockLevel']?.toString() ?? '0';
      _batchNumberController.text = _originalValues!['batchNumber'] ?? '';
      _expiryDateController.text = DateFormat('yyyy-MM-dd').format(_originalValues!['expiryDate'] ?? DateTime.now());
      _barcodeController.text = _originalValues!['barcode'] ?? '';
      _unitTypeController.text = _originalValues!['unitType'] ?? '';
      _unitsPerPackController.text = _originalValues!['unitsPerPack']?.toString() ?? '1';
      _descriptionController.text = _originalValues!['description'] ?? '';
    }
    
    setState(() {
      _isEditing = false;
    });
  }

  Future<void> _saveMedicine() async {
    if (_medicine == null) return;
    if (!_validateInputs()) return;

    setState(() => _isSaving = true);

    try {
      final unitCost = double.tryParse(_unitCostController.text) ?? 0;
      final wholesalePrice = double.tryParse(_wholesalePriceController.text) ?? 0;
      final retailPrice = double.tryParse(_retailPriceController.text) ?? 0;
      final discountPercentage = double.tryParse(_discountPercentageController.text) ?? 0;
      final quantity = int.tryParse(_quantityController.text) ?? 0;
      final minStockLevel = int.tryParse(_minStockController.text) ?? 0;
      final unitsPerPack = int.tryParse(_unitsPerPackController.text) ?? 1;
      final expiryDate = DateFormat('yyyy-MM-dd').parse(_expiryDateController.text);

      final updatedData = {
        'name': _nameController.text.trim(),
        'generic_name': _genericNameController.text.trim(),
        'category': _medicine!.categoryId,
        'supplier': _medicine!.supplierId,
        'unit_cost': unitCost,
        'wholesale_price': wholesalePrice,
        'retail_price': retailPrice,
        'discount_percentage': discountPercentage,
        'quantity': quantity,
        'min_stock_level': minStockLevel,
        'unit_type': _unitTypeController.text.trim(),
        'units_per_pack': unitsPerPack,
        'batch_number': _batchNumberController.text.trim(),
        'barcode': _barcodeController.text.trim(),
        'description': _descriptionController.text.trim(),
        'expiry_date': DateFormat('yyyy-MM-dd').format(expiryDate),
      };

      final success = await context.read<MedicineProvider>().updateMedicine(
        _medicine!.id,
        updatedData,
      );

      setState(() => _isSaving = false);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Medicine updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _isEditing = false;
          _loadMedicine();
        });
      } else {
        final error = context.read<MedicineProvider>().error ?? 'Failed to update medicine';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  bool _validateInputs() {
    if (_nameController.text.trim().isEmpty) {
      _showError('Please enter medicine name');
      return false;
    }
    if (_genericNameController.text.trim().isEmpty) {
      _showError('Please enter generic name');
      return false;
    }
    if (_retailPriceController.text.trim().isEmpty) {
      _showError('Please enter retail price');
      return false;
    }
    if (double.tryParse(_retailPriceController.text) == null) {
      _showError('Please enter a valid retail price');
      return false;
    }
    if (_quantityController.text.trim().isEmpty) {
      _showError('Please enter quantity');
      return false;
    }
    if (int.tryParse(_quantityController.text) == null) {
      _showError('Please enter a valid quantity');
      return false;
    }
    if (_minStockController.text.trim().isEmpty) {
      _showError('Please enter minimum stock level');
      return false;
    }
    if (int.tryParse(_minStockController.text) == null) {
      _showError('Please enter a valid minimum stock level');
      return false;
    }
    if (_expiryDateController.text.trim().isEmpty) {
      _showError('Please enter expiry date');
      return false;
    }
    
    try {
      DateFormat('yyyy-MM-dd').parse(_expiryDateController.text);
    } catch (e) {
      _showError('Please enter a valid expiry date (YYYY-MM-DD)');
      return false;
    }
    
    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<void> _deleteMedicine() async {
    if (_medicine == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red.shade700),
              const SizedBox(width: 8),
              Text(
                'Delete Medicine',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete "${_medicine!.name}"?',
                style: GoogleFonts.poppins(fontSize: 15),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠️ WARNING:',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.red.shade800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'This action cannot be undone!\nThe medicine will be permanently removed from the database.',
                      style: GoogleFonts.poppins(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Cancel',
                style: GoogleFonts.poppins(color: Colors.grey.shade700),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Delete',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isSaving = true);

    final success = await context.read<MedicineProvider>().deleteMedicine(_medicine!.id);

    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Medicine deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<MedicineProvider>().error ?? 'Failed to delete medicine'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _selectExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      _expiryDateController.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _genericNameController.dispose();
    _retailPriceController.dispose();
    _wholesalePriceController.dispose();
    _unitCostController.dispose();
    _discountPercentageController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    _batchNumberController.dispose();
    _expiryDateController.dispose();
    _barcodeController.dispose();
    _unitTypeController.dispose();
    _unitsPerPackController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine Details'),
        backgroundColor: AppConstants.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_isEditing) {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Discard Changes?'),
                  content: const Text('You have unsaved changes. Are you sure you want to leave?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Stay'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      child: const Text('Leave'),
                    ),
                  ],
                ),
              );
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          if (!_isEditing && _medicine != null)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () {
                setState(() {
                  _isEditing = true;
                });
              },
              tooltip: 'Edit Medicine',
            ),
          if (!_isEditing && _medicine != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _deleteMedicine,
              tooltip: 'Delete Medicine',
            ),
          if (_isEditing)
            TextButton(
              onPressed: _isSaving ? null : _cancelEditing,
              child: const Text('Cancel', style: TextStyle(color: Colors.white)),
            ),
          if (_isEditing)
            SizedBox(
              width: 80,
              height: 36,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveMedicine,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppConstants.primaryColor,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(0, 36),
                ),
                child: _isSaving 
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppConstants.primaryColor,
                        ),
                      )
                    : const Text('Save', style: TextStyle(fontSize: 14)),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _medicine == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                      const SizedBox(height: 16),
                      Text(
                        'Medicine not found',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStatusCard(_medicine!),
                      const SizedBox(height: 16),
                      
                      // Basic Information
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
                                ),
                              ),
                              const Divider(),
                              _buildEditableField(
                                'Medicine Name',
                                _nameController,
                                Icons.medical_services,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Generic Name',
                                _genericNameController,
                                Icons.science,
                              ),
                              const SizedBox(height: 12),
                              _buildInfoRow('Category', _medicine!.categoryName ?? 'N/A'),
                              const SizedBox(height: 12),
                              _buildInfoRow('Supplier', _medicine!.supplierName ?? 'N/A'),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Batch Number',
                                _batchNumberController,
                                Icons.numbers,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Barcode',
                                _barcodeController,
                                Icons.qr_code,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Pricing Information
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Pricing Information',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Divider(),
                              _buildEditableField(
                                'Unit Cost (UGX)',
                                _unitCostController,
                                Icons.shopping_cart,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Wholesale Price (UGX)',
                                _wholesalePriceController,
                                Icons.inventory,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Retail Price (UGX)',
                                _retailPriceController,
                                Icons.attach_money,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Discount (%)',
                                _discountPercentageController,
                                Icons.local_offer,
                                keyboardType: TextInputType.number,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Stock Information
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stock Information',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Divider(),
                              _buildEditableField(
                                'Current Stock',
                                _quantityController,
                                Icons.inventory,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Minimum Stock Level',
                                _minStockController,
                                Icons.warning,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Unit Type',
                                _unitTypeController,
                                Icons.category,
                              ),
                              const SizedBox(height: 12),
                              _buildEditableField(
                                'Units Per Pack',
                                _unitsPerPackController,
                                Icons.production_quantity_limits,
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 12),
                              // ✅ FIXED: Removed InkWell and used GestureDetector with proper handling
                              GestureDetector(
                                onTap: _isEditing ? _selectExpiryDate : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: Colors.grey.shade300),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.calendar_today, size: 20, color: Colors.grey.shade500),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          _expiryDateController.text,
                                          style: GoogleFonts.poppins(fontSize: 14),
                                        ),
                                      ),
                                      if (_isEditing)
                                        Icon(Icons.date_range, size: 20, color: AppConstants.primaryColor),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Description
                      if (_descriptionController.text.isNotEmpty || _isEditing)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Description',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Divider(),
                                _buildEditableField(
                                  'Description',
                                  _descriptionController,
                                  Icons.description,
                                  maxLines: 3,
                                ),
                              ],
                            ),
                          ),
                        ),
                      
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatusCard(Medicine medicine) {
    Color statusColor;
    IconData statusIcon;
    String statusText;
    String statusDetails;
    
    if (medicine.isExpired) {
      statusColor = Colors.red;
      statusIcon = Icons.dangerous;
      statusText = 'EXPIRED';
      statusDetails = 'This medicine expired on ${DateFormat('yyyy-MM-dd').format(medicine.expiryDate)}';
    } else if (medicine.isLowStock) {
      statusColor = Colors.orange;
      statusIcon = Icons.warning;
      statusText = 'LOW STOCK';
      statusDetails = 'Current stock: ${medicine.quantity} (Min: ${medicine.minStockLevel})';
    } else if (medicine.isNearingExpiry) {
      statusColor = Colors.blue;
      statusIcon = Icons.event;
      statusText = 'EXPIRING SOON';
      statusDetails = 'Expires in ${medicine.daysUntilExpiry} days';
    } else {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
      statusText = 'GOOD';
      statusDetails = 'Stock: ${medicine.quantity} units';
    }
    
    return Card(
      color: statusColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(statusIcon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                  Text(
                    statusDetails,
                    style: GoogleFonts.poppins(fontSize: 12),
                  ),
                  if (medicine.isExpired)
                    Text(
                      '⚠️ This medicine should be removed from active inventory',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditableField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          enabled: _isEditing,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: GoogleFonts.poppins(fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: Colors.grey.shade500),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: AppConstants.primaryColor, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? 'N/A' : value,
            style: GoogleFonts.poppins(fontSize: 12),
          ),
        ),
      ],
    );
  }
}