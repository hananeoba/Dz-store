import '../entities/product.dart';
import '../repositories/product_repository.dart';

final class GetProducts {
  const GetProducts(this._products);

  final ProductRepository _products;

  Future<List<Product>> call() => _products.getAll();
}
