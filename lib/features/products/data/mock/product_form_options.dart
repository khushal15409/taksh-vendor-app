/// Static dropdown options for the product form.
const Map<String, List<String>> mockCategoryTree = {
  'Grocery': ['Atta & Flours', 'Spices', 'Salt & Sugar', 'Rice & Pulses'],
  'Dairy & Eggs': ['Milk', 'Curd & Paneer', 'Eggs'],
  'Fashion': ['T-Shirts', 'Jeans', 'Kurtas'],
  'Electronics': ['Headphones', 'Chargers', 'Smart Watches'],
  'Home & Kitchen': ['Tableware', 'Storage', 'Cookware'],
};

const List<String> mockBrands = ['Aashirvaad', 'Amul', 'Tata', 'Roadster', 'boAt', 'Organic India'];

const List<String> gstSlabs = ['0%', '5%', '12%', '18%', '28%'];

const Map<String, String> pricingTypes = {
  'NONE_MRP': 'None MRP Product',
  'MRP': 'MRP Product',
};

const Map<String, String> foodTypes = {
  'none': 'Not categorised',
  'veg': 'Veg',
  'non_veg': 'Non-veg',
};

/// HSN suggestions by sub category (the web page suggests from the category).
const Map<String, List<String>> mockHsnSuggestions = {
  'Atta & Flours': ['1101', '1102'],
  'Spices': ['0910', '0904'],
  'Salt & Sugar': ['2501', '1701'],
  'Milk': ['0401'],
  'T-Shirts': ['6109'],
  'Headphones': ['8518'],
  'Tableware': ['6912', '7013'],
};
