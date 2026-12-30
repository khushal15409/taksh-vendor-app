import 'package:equatable/equatable.dart';

/// One row of the Attributes list.
class ProductAttribute extends Equatable {
  const ProductAttribute({
    required this.id,
    required this.name,
    required this.values,
    required this.valuesCount,
    this.categories = const [],
  });

  final int id;
  final String name;

  /// The first few values only; [valuesCount] has the full number.
  final List<String> values;
  final int valuesCount;

  /// Names of the categories the attribute is limited to (empty = all categories).
  final List<String> categories;

  @override
  List<Object?> get props => [id, name, values, valuesCount, categories];
}

class AttributesPageData {
  const AttributesPageData({required this.items, required this.page, required this.lastPage, required this.total});
  final List<ProductAttribute> items;
  final int page;
  final int lastPage;
  final int total;
}

class AttributeCategory extends Equatable {
  const AttributeCategory({required this.id, required this.name, this.parentId});
  final int id;
  final String name;
  final int? parentId;

  @override
  List<Object?> get props => [id, name, parentId];
}

class AttributeValue {
  const AttributeValue({required this.id, required this.value, this.categoryIds = const [], this.locked = false});
  final int id;
  final String value;

  /// Categories this value is limited to (empty = all).
  final List<int> categoryIds;

  /// Used by a product variant, so it cannot be removed.
  final bool locked;
}

/// What the add / edit form starts from. Adding: only [categories] is filled.
class AttributeFormData {
  const AttributeFormData({
    required this.categories,
    this.name = '',
    this.categoryIds = const [],
    this.values = const [],
  });

  /// Every category, parents first.
  final List<AttributeCategory> categories;
  final String name;
  final List<int> categoryIds;
  final List<AttributeValue> values;
}

/// What the form sends. [existing], [removed] and [valueCategories] only matter when editing.
class AttributeDraft {
  const AttributeDraft({
    required this.name,
    required this.limitToCategories,
    required this.categoryIds,
    required this.newValues,
    this.existing = const {},
    this.removed = const [],
    this.valueCategories = const {},
  });
  final String name;
  final bool limitToCategories;
  final List<int> categoryIds;
  final List<String> newValues;

  /// Value id -> its text.
  final Map<int, String> existing;
  final List<int> removed;

  /// Value id -> category ids (empty = all).
  final Map<int, List<int>> valueCategories;
}
