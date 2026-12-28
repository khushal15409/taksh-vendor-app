import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/product.dart';

class ProductCategoryOption {
  const ProductCategoryOption({
    required this.id,
    required this.name,
    required this.deliveryType,
    this.children = const [],
  });
  final int id;
  final String name;
  final String deliveryType;
  final List<ProductCategoryOption> children;

  factory ProductCategoryOption.fromJson(Map<String, dynamic> json) =>
      ProductCategoryOption(
        id: (json['id'] as num).toInt(),
        name: '${json['name'] ?? ''}',
        deliveryType: '${json['delivery_type'] ?? 'both'}',
        children: [
          for (final row
              in (json['children'] is List
                  ? json['children'] as List
                  : const []))
            if (row is Map)
              ProductCategoryOption.fromJson(Map<String, dynamic>.from(row)),
        ],
      );
}

class ProductBrandOption {
  const ProductBrandOption({required this.id, required this.name});
  final int id;
  final String name;
}

class ProductAttributeValueOption {
  const ProductAttributeValueOption({required this.id, required this.value});
  final int id;
  final String value;
}

class ProductAttributeOption {
  const ProductAttributeOption({
    required this.id,
    required this.name,
    required this.values,
  });
  final int id;
  final String name;
  final List<ProductAttributeValueOption> values;
}

class ProductFormOptions {
  const ProductFormOptions({
    required this.categories,
    required this.brands,
    required this.attributes,
    required this.gstSlabs,
  });
  final List<ProductCategoryOption> categories;
  final List<ProductBrandOption> brands;
  final List<ProductAttributeOption> attributes;
  final List<double> gstSlabs;
}

class ProductRemoteDataSource {
  const ProductRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<Product>> list({
    String status = 'all',
    String kind = 'all',
    String search = '',
  }) async {
    final response = await _api.get(
      ApiConstants.products,
      query: {
        'status': status,
        'kind': kind,
        'per_page': 100,
        if (search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final data = _data(response.data);
    final rows = data['products'] is List ? data['products'] as List : const [];
    return [
      for (final row in rows)
        if (row is Map) Product.fromApi(Map<String, dynamic>.from(row)),
    ];
  }

  Future<Product> detail(Object id) async {
    final response = await _api.get(ApiConstants.product(id));
    final value = _data(response.data)['product'];
    if (value is! Map)
      throw const ServerException('Unexpected product response.');
    return Product.fromApi(Map<String, dynamic>.from(value));
  }

  Future<ProductFormOptions> options({int? categoryId}) async {
    final response = await _api.get(
      ApiConstants.productOptions,
      query: {if (categoryId != null) 'category_id': categoryId},
    );
    final data = _data(response.data);
    final categoryRows = data['categories'] is List
        ? data['categories'] as List
        : const [];
    final brandRows = data['brands'] is List
        ? data['brands'] as List
        : const [];
    final attributeRows = data['attributes'] is List
        ? data['attributes'] as List
        : const [];
    final gstRows = data['gst_slabs'] is List
        ? data['gst_slabs'] as List
        : const [];
    return ProductFormOptions(
      categories: [
        for (final row in categoryRows)
          if (row is Map)
            ProductCategoryOption.fromJson(Map<String, dynamic>.from(row)),
      ],
      brands: [
        for (final row in brandRows)
          if (row is Map)
            ProductBrandOption(
              id: (row['id'] as num).toInt(),
              name: '${row['name'] ?? ''}',
            ),
      ],
      attributes: [
        for (final row in attributeRows)
          if (row is Map)
            ProductAttributeOption(
              id: (row['id'] as num).toInt(),
              name: '${row['name'] ?? ''}',
              values: [
                for (final value
                    in (row['values'] is List
                        ? row['values'] as List
                        : const []))
                  if (value is Map)
                    ProductAttributeValueOption(
                      id: (value['id'] as num).toInt(),
                      value: '${value['value'] ?? ''}',
                    ),
              ],
            ),
      ],
      gstSlabs: [
        for (final value in gstRows)
          if (value is num) value.toDouble(),
      ],
    );
  }

  Future<void> save({
    String? id,
    required Map<String, String> fields,
    required List<Map<String, dynamic>> variants,
    required List<String> imagePaths,
  }) async {
    final form = FormData();
    fields.forEach((key, value) => form.fields.add(MapEntry(key, value)));
    form.fields.add(MapEntry('variants', jsonEncode(variants)));
    for (final path in imagePaths) {
      form.files.add(MapEntry('images[]', await MultipartFile.fromFile(path)));
    }
    final response = id == null
        ? await _api.post(
            ApiConstants.products,
            data: form,
            timeout: ApiConstants.uploadTimeout,
          )
        : await _api.post(
            ApiConstants.product(id),
            data: form,
            timeout: ApiConstants.uploadTimeout,
          );
    _data(response.data);
  }

  Future<ProductBrandOption> addBrand({
    required String name,
    required int categoryId,
  }) async {
    final response = await _api.post(
      ApiConstants.productBrands,
      data: {'name': name, 'category_id': categoryId},
    );
    final data = _data(response.data);
    return ProductBrandOption(
      id: (data['id'] as num).toInt(),
      name: '${data['name'] ?? name}',
    );
  }

  Future<void> delete(Object id) async =>
      _data((await _api.delete(ApiConstants.product(id))).data);

  Future<bool> toggleStatus(Object id) async {
    final response = await _api.post(ApiConstants.productToggle(id));
    return _data(response.data)['on_sale'] == true;
  }

  Future<void> deleteImage(Object id, Object imageId) async =>
      _data((await _api.delete(ApiConstants.productImage(id, imageId))).data);

  Map<String, dynamic> _data(dynamic body) {
    if (body is! Map || body['success'] != true) {
      throw ServerException(
        body is Map
            ? '${body['message'] ?? 'Request failed'}'
            : 'Unexpected response from the server.',
      );
    }
    final data = body['data'];
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}
