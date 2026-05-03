import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/cart_item.dart';
import 'package:billing_app/features/product/domain/entities/product.dart';
import 'package:billing_app/features/product/domain/usecases/product_usecases.dart';
import '../../../../core/utils/printer_helper.dart';
import '../../../../core/data/hive_database.dart';
import 'package:billing_app/features/inventory/data/models/inventory_item_model.dart';
import 'package:billing_app/features/inventory/data/models/transaction_log_model.dart';

part 'billing_event.dart';
part 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  final GetProductByBarcodeUseCase getProductByBarcodeUseCase;

  BillingBloc({required this.getProductByBarcodeUseCase})
      : super(const BillingState()) {
    on<ScanBarcodeEvent>(_onScanBarcode);
    on<AddProductToCartEvent>(_onAddProductToCart);
    on<RemoveProductFromCartEvent>(_onRemoveProductFromCart);
    on<UpdateQuantityEvent>(_onUpdateQuantity);
    on<ClearCartEvent>(_onClearCart);
    on<PrintReceiptEvent>(_onPrintReceipt);
  }

  Future<void> _onScanBarcode(
      ScanBarcodeEvent event, Emitter<BillingState> emit) async {
    final result = await getProductByBarcodeUseCase(event.barcode);
    result.fold(
      (failure) => emit(
          state.copyWith(error: 'لم يتم العثور على الصنف: ${event.barcode}')),
      (product) {
        add(AddProductToCartEvent(product));
      },
    );
  }

  void _onAddProductToCart(
      AddProductToCartEvent event, Emitter<BillingState> emit) {
    // Clear error when adding
    final cleanState = state.copyWith(error: null);

    final existingIndex = cleanState.cartItems
        .indexWhere((item) => item.product.id == event.product.id);
    if (existingIndex >= 0) {
      final existingItem = cleanState.cartItems[existingIndex];
      final backendItems = List<CartItem>.from(cleanState.cartItems);
      backendItems[existingIndex] =
          existingItem.copyWith(quantity: existingItem.quantity + 1);
      emit(cleanState.copyWith(cartItems: backendItems, error: null));
    } else {
      final newItem = CartItem(product: event.product);
      emit(cleanState.copyWith(
          cartItems: [...cleanState.cartItems, newItem], error: null));
    }
  }

  void _onRemoveProductFromCart(
      RemoveProductFromCartEvent event, Emitter<BillingState> emit) {
    final updatedList = state.cartItems
        .where((item) => item.product.id != event.productId)
        .toList();
    emit(state.copyWith(cartItems: updatedList));
  }

  void _onUpdateQuantity(
      UpdateQuantityEvent event, Emitter<BillingState> emit) {
    if (event.quantity <= 0) {
      add(RemoveProductFromCartEvent(event.productId));
      return;
    }

    final index = state.cartItems
        .indexWhere((item) => item.product.id == event.productId);
    if (index >= 0) {
      final items = List<CartItem>.from(state.cartItems);
      items[index] = items[index].copyWith(quantity: event.quantity);
      emit(state.copyWith(cartItems: items));
    }
  }

  void _onClearCart(ClearCartEvent event, Emitter<BillingState> emit) {
    emit(const BillingState());
  }

  Future<void> _onPrintReceipt(
      PrintReceiptEvent event, Emitter<BillingState> emit) async {
    final printerHelper = PrinterHelper();

    if (!printerHelper.isConnected) {
      final savedMac = HiveDatabase.settingsBox.get('printer_mac');
      if (savedMac != null) {
        final connected = await printerHelper.connect(savedMac);
        if (!connected) {
          emit(state.copyWith(
              error: 'فشل الاتصال التلقائي بالطابعة!', clearError: false));
          emit(state.copyWith(clearError: true));
          return;
        }
      } else {
        emit(state.copyWith(
            error: 'الطابعة غير متصلة ولم يتم العثور على طابعة محفوظة!',
            clearError: false));
        emit(state.copyWith(clearError: true));
        return;
      }
    }

    // Before printing: compute required inventory from saved product recipes,
    // check availability, deduct, and record transaction log.
    emit(state.copyWith(
        isPrinting: true, printSuccess: false, clearError: true));

    try {
      final settings = HiveDatabase.settingsBox;
      final recipes =
          (settings.get('product_recipes') as Map<dynamic, dynamic>?) ?? {};

      // accumulate required amounts per inventory id
      final Map<String, double> required =
          {}; // id -> amount (L for fluids, pcs for pieces)
      double totalExpenses = 0.0;
      double totalCostBeforeProfit = 0.0;

      for (final cartItem in state.cartItems) {
        final prod = cartItem.product;
        final qty = cartItem.quantity;
        final recipe = recipes[prod.id] as Map<dynamic, dynamic>?;
        if (recipe == null) continue;

        // alcohol
        final alcoholId = recipe['alcoholId'] as String?;
        final alcoholPercent = (recipe['alcoholPercent'] ?? 100) as num;
        final bottleVolumeMl = (recipe['bottleVolumeMl'] ?? 0) as num;
        if (alcoholId != null) {
          final litersPerBottle = (bottleVolumeMl.toDouble() / 1000.0) *
              (alcoholPercent.toDouble() / 100.0);
          final needed = litersPerBottle * qty;
          required[alcoholId] = (required[alcoholId] ?? 0) + needed;
        }

        // oil
        final oilId = recipe['oilId'] as String?;
        final oilAmountMl = (recipe['oilAmountMl'] ?? 0) as num;
        if (oilId != null && oilAmountMl.toDouble() > 0) {
          final liters = oilAmountMl.toDouble() / 1000.0 * qty;
          required[oilId] = (required[oilId] ?? 0) + liters;
        }

        // bottle (pcs)
        final bottleId = recipe['bottleId'] as String?;
        if (bottleId != null) {
          required[bottleId] = (required[bottleId] ?? 0) + qty.toDouble();
        }

        // packaging
        final packagingId = recipe['packagingId'] as String?;
        final packagingCount = (recipe['packagingCount'] ?? 1) as num;
        if (packagingId != null) {
          required[packagingId] = (required[packagingId] ?? 0) +
              packagingCount.toDouble() * qty.toDouble();
        }

        // expenses per product
        totalExpenses +=
            ((recipe['expenses'] ?? 0) as num).toDouble() * qty.toDouble();
      }

      // Check availability and compute cost for required items
      final shortages = <String>[];
      final invBox = HiveDatabase.inventoryBox;
      for (final entry in required.entries) {
        final id = entry.key;
        final need = entry.value;
        final model = invBox.get(id);
        if (model == null) {
          shortages.add('عنصر مفقود ($id)');
          continue;
        }
        final available = model.quantity;
        if (available < need) {
          shortages.add(
              '${model.name}: المطلوب ${need.toStringAsFixed(3)} ${model.unit}، المتاح ${available.toStringAsFixed(3)}');
        }
        // accumulate cost
        totalCostBeforeProfit += model.pricePerUnit * need;
      }

      if (shortages.isNotEmpty) {
        emit(state.copyWith(
            isPrinting: false,
            error: 'المخزون غير كافٍ: ${shortages.join('؛ ')}',
            clearError: false));
        emit(state.copyWith(clearError: true));
        return;
      }

      // Deduct inventory
      for (final entry in required.entries) {
        final id = entry.key;
        final need = entry.value;
        final model = invBox.get(id);
        if (model == null) continue;
        final updated = InventoryItemModel(
          id: model.id,
          name: model.name,
          category: model.category,
          quantity: model.quantity - need,
          unit: model.unit,
          pricePerUnit: model.pricePerUnit,
          capacityMl: model.capacityMl,
        );
        await invBox.put(id, updated);
      }

      // Build transaction log details
      final details = {
        'items': state.cartItems
            .map((c) => {
                  'productId': c.product.id,
                  'name': c.product.name,
                  'qty': c.quantity,
                  'unitPrice': c.product.price,
                  'total': c.total,
                })
            .toList(),
        'deducted': required.map((k, v) => MapEntry(k, v)),
      };

      final double totalBeforeProfitWithExpenses =
          totalCostBeforeProfit + totalExpenses;

      final transactionId = DateTime.now().millisecondsSinceEpoch.toString();
      final shippingCost = event.shippingCost;
      final grandTotal = state.totalAmount + shippingCost;

      final log = TransactionLogModel(
        id: transactionId,
        timestamp: DateTime.now(),
        details: details,
        totalCostBeforeProfit: totalCostBeforeProfit,
        expenses: totalExpenses,
        shippingCost: shippingCost,
        deliveryMethod: event.deliveryMethod,
        customerName: event.customerName,
        customerAddress: event.customerAddress,
        customerPhone1: event.customerPhone1,
        customerPhone2: event.customerPhone2,
        profitAmount: state.totalAmount - totalBeforeProfitWithExpenses,
        finalAmount: grandTotal,
      );

      await HiveDatabase.transactionBox.put(transactionId, log);

      // Proceed to printing
      final items = state.cartItems
          .map((item) => {
                'name': item.product.name,
                'qty': item.quantity,
                'price': item.product.price,
                'total': item.total,
              })
          .toList();

      await printerHelper.printReceipt(
          shopName: event.shopName,
          address1: event.address1,
          address2: event.address2,
          phone: event.phone,
          logoAssetPath: event.logoAssetPath,
          items: items,
          total: state.totalAmount,
          shippingCost: shippingCost,
          grandTotal: grandTotal,
          deliveryMethod: event.deliveryMethod,
          customerName: event.customerName,
          customerAddress: event.customerAddress,
          customerPhone1: event.customerPhone1,
          customerPhone2: event.customerPhone2,
          footer: event.footer);

      emit(state.copyWith(isPrinting: false, printSuccess: true));
    } catch (e) {
      emit(state.copyWith(
          isPrinting: false,
          error: 'فشلت الطباعة أو تحديث المخزون: $e',
          clearError: false));
      emit(state.copyWith(clearError: true));
    }
  }
}
