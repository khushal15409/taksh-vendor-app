class KpiTodo {
  const KpiTodo(this.urgency, this.text, this.action);

  /// 'high' | 'medium' | 'low'
  final String urgency;
  final String text;
  final String action;
}

const List<KpiTodo> kMockKpiTodo = <KpiTodo>[
  KpiTodo('high', '3 new orders are waiting for you to accept.', 'Review orders'),
  KpiTodo('high', '2 products are out of stock.', 'Update stock'),
  KpiTodo('medium', '1 return request needs a decision.', 'View returns'),
  KpiTodo('low', 'Add your pickup timings to get faster deliveries.', 'Open settings'),
];

class KpiStockRow {
  const KpiStockRow(this.name, this.sku, this.available);
  final String name;
  final String sku;
  final int available;
}

const List<KpiStockRow> kMockKpiStock = <KpiStockRow>[
  KpiStockRow('Aashirvaad Atta 5 kg', 'ATT-5KG-01', 0),
  KpiStockRow('Tata Salt 1 kg', 'SLT-1KG-04', 0),
  KpiStockRow('Fortune Sunflower Oil 1 L', 'OIL-1L-02', 4),
  KpiStockRow('Amul Butter 500 g', 'BTR-500-07', 6),
];

/// Earnings (INR) for the last 14 days, oldest first.
const List<double> kMockKpiTrend = <double>[
  1200, 1850, 0, 2400, 3100, 2750, 1900, 2200, 3600, 4100, 2950, 3300, 3850, 4520,
];
const List<String> kMockKpiTrendDates = <String>[
  '8 Dec', '9 Dec', '10 Dec', '11 Dec', '12 Dec', '13 Dec', '14 Dec',
  '15 Dec', '16 Dec', '17 Dec', '18 Dec', '19 Dec', '20 Dec', '21 Dec',
];
