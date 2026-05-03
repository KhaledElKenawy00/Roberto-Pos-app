import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/data/hive_database.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../models/inventory_item_model.dart';
import '../../../product/data/models/product_model.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  @override
  Future<Either<Failure, List<InventoryItem>>> getItems() async {
    try {
      final box = HiveDatabase.inventoryBox;
      final items = box.values.toList();
      return Right(items.map((e) => e.toEntity()).toList());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, InventoryItem>> getItemById(String id) async {
    try {
      final box = HiveDatabase.inventoryBox;
      final InventoryItemModel? model = box.get(id);
      if (model == null) throw Exception('Item not found');
      return Right(model.toEntity());
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> addItem(InventoryItem item) async {
    try {
      final box = HiveDatabase.inventoryBox;
      final model = InventoryItemModel.fromEntity(item);
      await box.put(model.id, model);
      await _updateProductsForInventoryChange(model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateItem(InventoryItem item) async {
    try {
      final box = HiveDatabase.inventoryBox;
      final model = InventoryItemModel.fromEntity(item);
      await box.put(model.id, model);
      await _updateProductsForInventoryChange(model);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  Future<void> _updateProductsForInventoryChange(
      InventoryItemModel changed) async {
    try {
      final settings = HiveDatabase.settingsBox;
      final productMap =
          settings.get('product_recipes') as Map<dynamic, dynamic>?;
      if (productMap == null) return;

      final updatedMap = Map<String, dynamic>.from(productMap);
      final productBox = HiveDatabase.productBox;

      for (final entry in productMap.entries) {
        final pid = entry.key as String;
        final recipe = Map<String, dynamic>.from(entry.value as Map);

        // if recipe references changed item, or if it's a bottle (capacity changed) we recompute
        if (recipe.values.any((v) => v == changed.id) ||
            changed.category == 'bottle') {
          // build computed price using current inventory
          double bottleVolumeMl = 0.0;
          if (recipe.containsKey('bottleVolumeMl') &&
              recipe['bottleVolumeMl'] != null) {
            try {
              bottleVolumeMl = (recipe['bottleVolumeMl'] as num).toDouble();
            } catch (_) {
              bottleVolumeMl = 0.0;
            }
          }

          // prefer bottle capacity from inventory if available
          final bottleId = recipe['bottleId'] as String?;
          if (bottleId != null) {
            final bmodel = HiveDatabase.inventoryBox.get(bottleId);
            if (bmodel != null) {
              bottleVolumeMl = bmodel.capacityMl ?? bottleVolumeMl;
            }
          }

          final alcoholId = recipe['alcoholId'] as String?;
          final alcoholPercent = (recipe['alcoholPercent'] ?? 100) as num;
          final oilId = recipe['oilId'] as String?;
          final oilAmountMl = (recipe['oilAmountMl'] ?? 0) as num;
          final packagingId = recipe['packagingId'] as String?;
          final packagingCount = (recipe['packagingCount'] ?? 1) as num;
          final expenses = (recipe['expenses'] ?? 0) as num;
          final profitPercent = (recipe['profitPercent'] ?? 0) as num;

          double alcoholCost = 0.0;
          if (alcoholId != null) {
            final am = HiveDatabase.inventoryBox.get(alcoholId);
            if (am != null) {
              alcoholCost = am.pricePerUnit *
                  (bottleVolumeMl / 1000.0) *
                  (alcoholPercent.toDouble() / 100.0);
            }
          }

          double oilCost = 0.0;
          if (oilId != null) {
            final om = HiveDatabase.inventoryBox.get(oilId);
            if (om != null) {
              oilCost = om.pricePerUnit * (oilAmountMl.toDouble() / 1000.0);
            }
          }

          double bottleCost = 0.0;
          if (bottleId != null) {
            final bm = HiveDatabase.inventoryBox.get(bottleId);
            if (bm != null) {
              bottleCost = bm.pricePerUnit;
            }
          }

          double packagingCost = 0.0;
          if (packagingId != null) {
            final pm = HiveDatabase.inventoryBox.get(packagingId);
            if (pm != null) {
              packagingCost = pm.pricePerUnit * packagingCount.toDouble();
            }
          }

          final totalBeforeProfit = alcoholCost +
              oilCost +
              bottleCost +
              packagingCost +
              expenses.toDouble();
          final profitAmount =
              totalBeforeProfit * (profitPercent.toDouble() / 100.0);
          final finalPrice = totalBeforeProfit + profitAmount;

          // update recipe stored finalPrice
          updatedMap[pid] = {
            ...Map<String, dynamic>.from(recipe),
            'finalPrice': finalPrice,
            'bottleVolumeMl': bottleVolumeMl,
          };

          // update product stored price if exists
          final pmodel = productBox.get(pid);
          if (pmodel != null) {
            final updatedProduct = ProductModel(
              id: pmodel.id,
              name: pmodel.name,
              barcode: pmodel.barcode,
              price: finalPrice,
              stock: pmodel.stock,
            );
            await productBox.put(pid, updatedProduct);
          }
        }
      }

      await settings.put('product_recipes', updatedMap);
    } catch (_) {}
  }

  @override
  Future<Either<Failure, void>> deleteItem(String id) async {
    try {
      final box = HiveDatabase.inventoryBox;
      await box.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}
