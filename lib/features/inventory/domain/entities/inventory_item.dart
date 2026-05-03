import 'package:equatable/equatable.dart';

class InventoryItem extends Equatable {
  final String id;
  final String name;
  final String category; // e.g. 'alcohol','bottle','packaging','oil'
  final double quantity; // amount in unit (liters or pieces)
  final String unit; // 'L' or 'pcs'
  final double pricePerUnit; // price per unit (per L or per piece)
  final double? capacityMl; // for bottles: capacity in ml (optional)

  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.pricePerUnit,
    this.capacityMl,
  });

  @override
  List<Object?> get props =>
      [id, name, category, quantity, unit, pricePerUnit, capacityMl];
}
