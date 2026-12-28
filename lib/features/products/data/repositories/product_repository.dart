import '../datasources/product_remote_data_source.dart';
import '../../domain/entities/product.dart';

class ProductRepository {
  const ProductRepository(this._remote);
  final ProductRemoteDataSource _remote;

  Future<List<Product>> list({
    String status = 'all',
    String kind = 'all',
    String search = '',
  }) => _remote.list(status: status, kind: kind, search: search);
  Future<Product> detail(Object id) => _remote.detail(id);
  Future<ProductFormOptions> options({int? categoryId}) =>
      _remote.options(categoryId: categoryId);
  Future<ProductBrandOption> addBrand({
    required String name,
    required int categoryId,
  }) => _remote.addBrand(name: name, categoryId: categoryId);
  Future<void> save({
    String? id,
    required Map<String, String> fields,
    required List<Map<String, dynamic>> variants,
    required List<String> imagePaths,
  }) => _remote.save(
    id: id,
    fields: fields,
    variants: variants,
    imagePaths: imagePaths,
  );
  Future<void> delete(Object id) => _remote.delete(id);
  Future<bool> toggleStatus(Object id) => _remote.toggleStatus(id);
  Future<void> deleteImage(Object id, Object imageId) =>
      _remote.deleteImage(id, imageId);
}
