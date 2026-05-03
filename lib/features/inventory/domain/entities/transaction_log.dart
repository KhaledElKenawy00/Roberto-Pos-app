import 'package:equatable/equatable.dart';

class TransactionLog extends Equatable {
  final String id;
  final DateTime timestamp;
  final Map<String, dynamic> details; // freeform details about deducted items
  final double totalCostBeforeProfit;
  final double expenses; // نسريات
  final double shippingCost;
  final String deliveryMethod;
  final String customerName;
  final String customerAddress;
  final String customerPhone1;
  final String customerPhone2;
  final double profitAmount;
  final double finalAmount;

  const TransactionLog({
    required this.id,
    required this.timestamp,
    required this.details,
    required this.totalCostBeforeProfit,
    required this.expenses,
    this.shippingCost = 0.0,
    this.deliveryMethod = 'pickup',
    this.customerName = '',
    this.customerAddress = '',
    this.customerPhone1 = '',
    this.customerPhone2 = '',
    required this.profitAmount,
    required this.finalAmount,
  });

  @override
  List<Object?> get props => [
        id,
        timestamp,
        details,
        totalCostBeforeProfit,
        expenses,
        shippingCost,
        deliveryMethod,
        customerName,
        customerAddress,
        customerPhone1,
        customerPhone2,
        profitAmount,
        finalAmount
      ];
}
