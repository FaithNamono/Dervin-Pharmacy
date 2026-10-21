// lib/screens/inventory/inventory_history_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../providers/inventory_provider.dart';
import '../../models/inventory_history.dart';
import '../../utils/constants.dart';

class InventoryHistoryScreen extends StatefulWidget {
  const InventoryHistoryScreen({super.key});

  @override
  State<InventoryHistoryScreen> createState() => _InventoryHistoryScreenState();
}

class _InventoryHistoryScreenState extends State<InventoryHistoryScreen> {
  String _selectedFilter = 'All';
  String _selectedPeriod = 'This Month';
  final List<String> _filters = ['All', 'Restock', 'Sale', 'Adjustment', 'Return'];
  final List<String> _periods = ['Today', 'This Week', 'This Month', 'All'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    final provider = Provider.of<InventoryProvider>(context, listen: false);
    await provider.loadInventoryHistory();
    await provider.loadInventorySummary();
  }

  /// ✅ FIXED: Actually applies the filters
  List<InventoryHistory> get _filteredHistory {
    final provider = Provider.of<InventoryProvider>(context, listen: false);
    var list = provider.history;

    // Filter by action type
    if (_selectedFilter != 'All') {
      list = list.where((h) =>
        h.actionType.toLowerCase() == _selectedFilter.toLowerCase()
      ).toList();
    }

    // Filter by period
    final now = DateTime.now();
    if (_selectedPeriod == 'Today') {
      list = list.where((h) =>
        h.createdAt.year == now.year &&
        h.createdAt.month == now.month &&
        h.createdAt.day == now.day
      ).toList();
    } else if (_selectedPeriod == 'This Week') {
      final weekAgo = now.subtract(const Duration(days: 7));
      list = list.where((h) => h.createdAt.isAfter(weekAgo)).toList();
    } else if (_selectedPeriod == 'This Month') {
      list = list.where((h) =>
        h.createdAt.year == now.year &&
        h.createdAt.month == now.month
      ).toList();
    }

    return list;
  }

  double get _totalValueOfFiltered =>
      _filteredHistory.fold(0.0, (sum, h) => sum + h.totalValue.abs());

  int get _totalQuantityOfFiltered =>
      _filteredHistory.fold(0, (sum, h) => sum + h.quantityChanged.abs());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory History'),
        backgroundColor: AppColors.primaryGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Consumer<InventoryProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.history.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = _filteredHistory;

          return Column(
            children: [
              _buildSummaryCards(provider),
              _buildFilters(),

              // ✅ Running total of filtered period
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: AppColors.primaryGreen.withOpacity(0.08),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Value ($_selectedPeriod)',
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            'UGX ${_totalValueOfFiltered.toStringAsFixed(0)}',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Total Quantity',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        Text(
                          '$_totalQuantityOfFiltered units',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: filtered.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        onRefresh: _loadData,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            return _buildHistoryCard(filtered[index]);
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards(InventoryProvider provider) {
    return Container(
      padding: const EdgeInsets.all(12),
      color: Colors.white,
      child: Row(
        children: [
          _buildSummaryCard(
            title: 'Restock Value',
            value: 'UGX ${provider.totalRestockValue.toStringAsFixed(0)}',
            icon: Icons.add_shopping_cart,
            color: Colors.green,
          ),
          _buildSummaryCard(
            title: 'Sale Value',
            value: 'UGX ${provider.totalSaleValue.toStringAsFixed(0)}',
            icon: Icons.shopping_cart,
            color: Colors.blue,
          ),
          _buildSummaryCard(
            title: 'Total Items',
            value: provider.totalMedicines.toString(),
            icon: Icons.medical_services,
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 9,
                color: Colors.grey.shade600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _filters.map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(filter, style: const TextStyle(fontSize: 11)),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedFilter = filter),
                    backgroundColor: Colors.grey.shade100,
                    selectedColor: AppColors.primaryGreen.withOpacity(0.2),
                    checkmarkColor: AppColors.primaryGreen,
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _periods.map((period) {
                final isSelected = _selectedPeriod == period;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(period, style: const TextStyle(fontSize: 11)),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedPeriod = period),
                    backgroundColor: Colors.grey.shade100,
                    selectedColor: Colors.blue.withOpacity(0.2),
                    checkmarkColor: Colors.blue,
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No inventory history found',
            style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            'Inventory changes will appear here',
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(InventoryHistory entry) {
    final isIncrease = entry.quantityChanged > 0;
    final color = _getActionColor(entry.actionType);
    final icon = _getActionIcon(entry.actionType);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: color.withOpacity(0.15),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.medicineName,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${entry.actionDisplay} • ${entry.performedByName}',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isIncrease ? Icons.arrow_upward : Icons.arrow_downward,
                        color: color,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${isIncrease ? '+' : ''}${entry.quantityChanged}',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfoChip(
                  Icons.attach_money,
                  'UGX ${entry.totalValue.abs().toStringAsFixed(0)}',
                  Colors.green,
                ),
                _buildInfoChip(
                  Icons.inventory,
                  'Stock: ${entry.previousQuantity} → ${entry.newQuantity}',
                  Colors.blue,
                ),
                _buildInfoChip(
                  Icons.access_time,
                  DateFormat('dd/MM HH:mm').format(entry.createdAt),
                  Colors.grey,
                ),
              ],
            ),
            if (entry.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                entry.notes,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (entry.reference.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Ref: ${entry.reference}',
                style: GoogleFonts.poppins(
                  fontSize: 10,
                  color: Colors.grey.shade400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String label, Color color) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: Colors.grey.shade700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Color _getActionColor(String actionType) {
    switch (actionType) {
      case 'restock': return Colors.green;
      case 'sale': return Colors.blue;
      case 'adjustment': return Colors.orange;
      case 'return': return Colors.purple;
      case 'expired': return Colors.red;
      case 'stock_take': return Colors.teal;
      default: return Colors.grey;
    }
  }

  IconData _getActionIcon(String actionType) {
    switch (actionType) {
      case 'restock': return Icons.add_shopping_cart;
      case 'sale': return Icons.shopping_cart;
      case 'adjustment': return Icons.tune;
      case 'return': return Icons.rotate_left;
      case 'expired': return Icons.warning;
      case 'stock_take': return Icons.inventory_2;
      default: return Icons.history;
    }
  }
}