class AttributeValue {
  const AttributeValue({required this.id, required this.value, this.categories = const [], this.locked = false});

  final String id;
  final String value;

  /// Categories this value is limited to (empty = all).
  final List<String> categories;

  /// Used by a product variant, so it cannot be removed.
  final bool locked;
}

class ProductAttribute {
  const ProductAttribute({
    required this.id,
    required this.name,
    required this.values,
    this.categories = const [],
  });

  final String id;
  final String name;
  final List<AttributeValue> values;

  /// Categories the attribute is limited to (empty = all categories).
  final List<String> categories;
}
