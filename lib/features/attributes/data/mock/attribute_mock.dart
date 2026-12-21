import '../../domain/entities/product_attribute.dart';

/// Category names the attribute form can limit to (parents first, children prefixed in the UI).
const List<String> mockAttributeCategories = [
  'Grocery',
  'Dairy & Eggs',
  'Fashion',
  'Electronics',
  'Home & Kitchen',
  'Beauty & Personal Care',
  'Snacks & Beverages',
];

const List<ProductAttribute> mockAttributes = [
  ProductAttribute(
    id: '1',
    name: 'Size',
    categories: ['Fashion'],
    values: [
      AttributeValue(id: '11', value: 'S'),
      AttributeValue(id: '12', value: 'M', locked: true),
      AttributeValue(id: '13', value: 'L', locked: true),
      AttributeValue(id: '14', value: 'XL'),
      AttributeValue(id: '15', value: 'XXL'),
    ],
  ),
  ProductAttribute(
    id: '2',
    name: 'Colour',
    values: [
      AttributeValue(id: '21', value: 'Black', locked: true),
      AttributeValue(id: '22', value: 'White', locked: true),
      AttributeValue(id: '23', value: 'Blue'),
      AttributeValue(id: '24', value: 'Red'),
      AttributeValue(id: '25', value: 'Green'),
      AttributeValue(id: '26', value: 'Yellow'),
      AttributeValue(id: '27', value: 'Grey'),
      AttributeValue(id: '28', value: 'Maroon'),
      AttributeValue(id: '29', value: 'Navy'),
      AttributeValue(id: '30', value: 'Pink'),
    ],
  ),
  ProductAttribute(
    id: '3',
    name: 'Weight',
    categories: ['Grocery', 'Dairy & Eggs'],
    values: [
      AttributeValue(id: '31', value: '200 g'),
      AttributeValue(id: '32', value: '500 g'),
      AttributeValue(id: '33', value: '1 kg'),
      AttributeValue(id: '34', value: '5 kg', locked: true),
      AttributeValue(id: '35', value: '10 kg', locked: true),
    ],
  ),
  ProductAttribute(
    id: '4',
    name: 'Pack',
    values: [
      AttributeValue(id: '41', value: 'Single'),
      AttributeValue(id: '42', value: 'Set of 3'),
      AttributeValue(id: '43', value: 'Set of 6'),
    ],
  ),
  ProductAttribute(id: '5', name: 'Flavour', categories: ['Snacks & Beverages'], values: []),
];
