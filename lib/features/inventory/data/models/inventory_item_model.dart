import 'package:hive/hive.dart';
import '../../domain/entities/inventory_item.dart';

class InventoryItemModel extends InventoryItem {
  const InventoryItemModel({
    required super.id,
    required super.name,
    required super.category,
    required super.quantity,
    required super.unit,
    required super.pricePerUnit,
    super.capacityMl,
  });

  factory InventoryItemModel.fromEntity(InventoryItem e) {
    return InventoryItemModel(
      id: e.id,
      name: e.name,
      category: e.category,
      quantity: e.quantity,
      unit: e.unit,
      pricePerUnit: e.pricePerUnit,
      capacityMl: e.capacityMl,
    );
  }

  InventoryItem toEntity() {
    return InventoryItem(
      id: id,
      name: name,
      category: category,
      quantity: quantity,
      unit: unit,
      pricePerUnit: pricePerUnit,
      capacityMl: capacityMl,
    );
  }
}

class InventoryItemModelAdapter extends TypeAdapter<InventoryItemModel> {
  @override
  final int typeId = 2;

  @override
  InventoryItemModel read(BinaryReader reader) {
    final id = reader.readString();
    final name = reader.readString();
    final category = reader.readString();
    final quantity = reader.readDouble();
    final unit = reader.readString();
    final pricePerUnit = reader.readDouble();
    // capacityMl was added later; if data not present, default to 0.0
    double capacityMl = 0.0;
    try {
      capacityMl = reader.readDouble();
    } catch (_) {
      capacityMl = 0.0;
    }
    return InventoryItemModel(
      id: id,
      name: name,
      category: category,
      quantity: quantity,
      unit: unit,
      pricePerUnit: pricePerUnit,
      capacityMl: capacityMl,
    );
  }

  @override
  void write(BinaryWriter writer, InventoryItemModel obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.category);
    writer.writeDouble(obj.quantity);
    writer.writeString(obj.unit);
    writer.writeDouble(obj.pricePerUnit);
    writer.writeDouble(obj.capacityMl ?? 0.0);
  }
}
