// lib/models/inventory_history.dart

class InventoryHistory {
  final int id;
  final int medicineId;
  final String medicineName;
  final String medicineCategory;
  final String actionType;
  final String actionDisplay;
  final int quantityChanged;
  final int previousQuantity;
  final int newQuantity;
  final double unitCost;
  final double totalValue;
  final String reference;
  final String notes;
  final String performedByName;
  final DateTime createdAt;

  InventoryHistory({
    required this.id,
    required this.medicineId,
    required this.medicineName,
    required this.medicineCategory,
    required this.actionType,
    required this.actionDisplay,
    required this.quantityChanged,
    required this.previousQuantity,
    required this.newQuantity,
    required this.unitCost,
    required this.totalValue,
    required this.reference,
    required this.notes,
    required this.performedByName,
    required this.createdAt,
  });

  factory InventoryHistory.fromJson(Map<String, dynamic> json) {
    return InventoryHistory(
      id: json['id'] ?? 0,
      medicineId: json['medicine'] ?? 0,
      medicineName: json['medicine_name'] ?? 'Unknown',
      medicineCategory: json['medicine_category'] ?? '',
      actionType: json['action_type'] ?? 'adjustment',
      actionDisplay: json['action_display'] ?? 'Adjustment',
      quantityChanged: json['quantity_changed'] ?? 0,
      previousQuantity: json['previous_quantity'] ?? 0,
      newQuantity: json['new_quantity'] ?? 0,
      unitCost: (json['unit_cost'] ?? 0).toDouble(),
      totalValue: (json['total_value'] ?? 0).toDouble(),
      reference: json['reference'] ?? '',
      notes: json['notes'] ?? '',
      performedByName: json['performed_by_name'] ?? 'Unknown',
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }
}