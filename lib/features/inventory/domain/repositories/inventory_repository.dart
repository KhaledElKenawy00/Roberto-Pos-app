import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../entities/inventory_item.dart';

abstract class InventoryRepository {
  Future<Either<Failure, List<InventoryItem>>> getItems();
  Future<Either<Failure, InventoryItem>> getItemById(String id);
  Future<Either<Failure, void>> addItem(InventoryItem item);
  Future<Either<Failure, void>> updateItem(InventoryItem item);
  Future<Either<Failure, void>> deleteItem(String id);
}
