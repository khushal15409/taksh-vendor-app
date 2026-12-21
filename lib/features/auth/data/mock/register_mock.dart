const List<String> kIndianStates = <String>[
  'Andhra Pradesh',
  'Assam',
  'Bihar',
  'Chhattisgarh',
  'Delhi',
  'Goa',
  'Gujarat',
  'Haryana',
  'Himachal Pradesh',
  'Jharkhand',
  'Karnataka',
  'Kerala',
  'Madhya Pradesh',
  'Maharashtra',
  'Odisha',
  'Punjab',
  'Rajasthan',
  'Tamil Nadu',
  'Telangana',
  'Uttar Pradesh',
  'Uttarakhand',
  'West Bengal',
];

/// What the "Verify GSTIN / Verify PAN" check returns in the mock.
class MockVerifiedBusiness {
  const MockVerifiedBusiness({
    required this.type,
    required this.idLabel,
    required this.idValue,
    required this.name,
    required this.address,
  });

  final String type;
  final String idLabel;
  final String idValue;
  final String name;
  final String address;
}

const MockVerifiedBusiness kMockGstBusiness = MockVerifiedBusiness(
  type: 'GST registered',
  idLabel: 'GSTIN',
  idValue: '24ABCDE1234F1Z5',
  name: 'Shree Ganesh General Store',
  address: '12, Ring Road, Surat, Gujarat - 395002',
);

const MockVerifiedBusiness kMockNonGstBusiness = MockVerifiedBusiness(
  type: 'Non-GST (EID)',
  idLabel: 'PAN',
  idValue: 'ABCDE1234F',
  name: 'Ramesh Kumar Patel',
  address: '45, Station Road, Ahmedabad, Gujarat - 380001',
);
