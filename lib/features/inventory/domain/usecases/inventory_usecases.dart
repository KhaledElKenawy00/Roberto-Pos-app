import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/inventory_item.dart';
import '../repositories/inventory_repository.dart';

class GetInventoryItemsUseCase
    implements UseCase<List<InventoryItem>, NoParams> {
  final InventoryRepository repository;
  GetInventoryItemsUseCase(this.repository);

  @override
  Future<Either<Failure, List<InventoryItem>>> call(NoParams params) {
    return repository.getItems();
  }
}

class GetInventoryItemByIdUseCase implements UseCase<InventoryItem, String> {
  final InventoryRepository repository;
  GetInventoryItemByIdUseCase(this.repository);

  @override
  Future<Either<Failure, InventoryItem>> call(String params) {
    return repository.getItemById(params);
  }
}

class AddInventoryItemUseCase implements UseCase<void, InventoryItem> {
  final InventoryRepository repository;
  AddInventoryItemUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(InventoryItem params) {
    return repository.addItem(params);
  }
}

class UpdateInventoryItemUseCase implements UseCase<void, InventoryItem> {
  final InventoryRepository repository;
  UpdateInventoryItemUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(InventoryItem params) {
    return repository.updateItem(params);
  }
}

class DeleteInventoryItemUseCase implements UseCase<void, String> {
  final InventoryRepository repository;
  DeleteInventoryItemUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String params) {
    return repository.deleteItem(params);
  }
}
