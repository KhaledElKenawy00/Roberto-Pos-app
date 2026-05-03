import 'package:hive/hive.dart';
import '../../domain/entities/transaction_log.dart';

class TransactionLogModel extends TransactionLog {
  const TransactionLogModel({
    required super.id,
    required super.timestamp,
    required super.details,
    required super.totalCostBeforeProfit,
    required super.expenses,
    super.shippingCost,
    super.deliveryMethod,
    super.customerName,
    super.customerAddress,
    super.customerPhone1,
    super.customerPhone2,
    required super.profitAmount,
    required super.finalAmount,
  });

  factory TransactionLogModel.fromEntity(TransactionLog e) {
    return TransactionLogModel(
      id: e.id,
      timestamp: e.timestamp,
      details: e.details,
      totalCostBeforeProfit: e.totalCostBeforeProfit,
      expenses: e.expenses,
      shippingCost: e.shippingCost,
      deliveryMethod: e.deliveryMethod,
      customerName: e.customerName,
      customerAddress: e.customerAddress,
      customerPhone1: e.customerPhone1,
      customerPhone2: e.customerPhone2,
      profitAmount: e.profitAmount,
      finalAmount: e.finalAmount,
    );
  }

  TransactionLog toEntity() {
    return TransactionLog(
      id: id,
      timestamp: timestamp,
      details: details,
      totalCostBeforeProfit: totalCostBeforeProfit,
      expenses: expenses,
      shippingCost: shippingCost,
      deliveryMethod: deliveryMethod,
      customerName: customerName,
      customerAddress: customerAddress,
      customerPhone1: customerPhone1,
      customerPhone2: customerPhone2,
      profitAmount: profitAmount,
      finalAmount: finalAmount,
    );
  }
}

class TransactionLogModelAdapter extends TypeAdapter<TransactionLogModel> {
  @override
  final int typeId = 3;

  @override
  TransactionLogModel read(BinaryReader reader) {
    final id = reader.readString();
    final timestamp = DateTime.fromMillisecondsSinceEpoch(reader.readInt());
    final details = Map<String, dynamic>.from(reader.readMap());
    final totalCostBeforeProfit = reader.readDouble();
    final expenses = reader.readDouble();
    final profitAmount = reader.readDouble();
    final finalAmount = reader.readDouble();
    double shippingCost = 0.0;
    String deliveryMethod = 'pickup';
    String customerName = '';
    String customerAddress = '';
    String customerPhone1 = '';
    String customerPhone2 = '';
    try {
      shippingCost = reader.readDouble();
      deliveryMethod = reader.readString();
      customerName = reader.readString();
      customerAddress = reader.readString();
      customerPhone1 = reader.readString();
      customerPhone2 = reader.readString();
    } catch (_) {}
    return TransactionLogModel(
      id: id,
      timestamp: timestamp,
      details: details,
      totalCostBeforeProfit: totalCostBeforeProfit,
      expenses: expenses,
      shippingCost: shippingCost,
      deliveryMethod: deliveryMethod,
      customerName: customerName,
      customerAddress: customerAddress,
      customerPhone1: customerPhone1,
      customerPhone2: customerPhone2,
      profitAmount: profitAmount,
      finalAmount: finalAmount,
    );
  }

  @override
  void write(BinaryWriter writer, TransactionLogModel obj) {
    writer.writeString(obj.id);
    writer.writeInt(obj.timestamp.millisecondsSinceEpoch);
    writer.writeMap(obj.details);
    writer.writeDouble(obj.totalCostBeforeProfit);
    writer.writeDouble(obj.expenses);
    writer.writeDouble(obj.profitAmount);
    writer.writeDouble(obj.finalAmount);
    writer.writeDouble(obj.shippingCost);
    writer.writeString(obj.deliveryMethod);
    writer.writeString(obj.customerName);
    writer.writeString(obj.customerAddress);
    writer.writeString(obj.customerPhone1);
    writer.writeString(obj.customerPhone2);
  }
}
