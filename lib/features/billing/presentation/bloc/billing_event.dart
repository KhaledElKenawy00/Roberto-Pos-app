part of 'billing_bloc.dart';

abstract class BillingEvent extends Equatable {
  const BillingEvent();
  @override
  List<Object> get props => [];
}

class ScanBarcodeEvent extends BillingEvent {
  final String barcode;
  const ScanBarcodeEvent(this.barcode);
  @override
  List<Object> get props => [barcode];
}

class AddProductToCartEvent extends BillingEvent {
  final Product product;
  const AddProductToCartEvent(this.product);
  @override
  List<Object> get props => [product];
}

class RemoveProductFromCartEvent extends BillingEvent {
  final String productId;
  const RemoveProductFromCartEvent(this.productId);
  @override
  List<Object> get props => [productId];
}

class UpdateQuantityEvent extends BillingEvent {
  final String productId;
  final int quantity;
  const UpdateQuantityEvent(this.productId, this.quantity);
  @override
  List<Object> get props => [productId, quantity];
}

class ClearCartEvent extends BillingEvent {}

class PrintReceiptEvent extends BillingEvent {
  final String shopName;
  final String address1;
  final String address2;
  final String phone;
  final String logoAssetPath;
  final String deliveryMethod;
  final double shippingCost;
  final String customerName;
  final String customerAddress;
  final String customerPhone1;
  final String customerPhone2;
  final String footer;

  const PrintReceiptEvent({
    required this.shopName,
    required this.address1,
    required this.address2,
    required this.phone,
    this.logoAssetPath = 'assets/Hunter_Z.png',
    this.deliveryMethod = 'pickup',
    this.shippingCost = 0.0,
    this.customerName = '',
    this.customerAddress = '',
    this.customerPhone1 = '',
    this.customerPhone2 = '',
    required this.footer,
  });

  @override
  List<Object> get props => [
        shopName,
        address1,
        address2,
        phone,
        logoAssetPath,
        deliveryMethod,
        shippingCost,
        customerName,
        customerAddress,
        customerPhone1,
        customerPhone2,
        footer,
      ];
}
