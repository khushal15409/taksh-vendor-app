import '../../domain/entities/inventory_item.dart';
import '../../domain/entities/supply.dart';

const List<InventoryItem> mockInventory = [
  InventoryItem(productId: '1', name: 'Cotton Kurta Set - Blue / M', sku: 'KRT-BL-M', qty: 42, selling: 899, charge: 60, youGet: 752.4),
  InventoryItem(productId: '1', name: 'Cotton Kurta Set - Blue / L', sku: 'KRT-BL-L', qty: 6, selling: 899, charge: 60, youGet: 752.4),
  InventoryItem(productId: '1', name: 'Cotton Kurta Set - Maroon / L', sku: 'KRT-MR-L', qty: 0, selling: 899, charge: 60, youGet: 752.4),
  InventoryItem(productId: '2', name: 'Bluetooth Neckband - Black', sku: 'NKB-BLK', qty: 28, selling: 1299, charge: 90, youGet: 1110.4),
  InventoryItem(productId: '3', name: 'Stainless Steel Lunch Box - 3 tier', sku: 'LNB-SS-3T', qty: 15, selling: 649, charge: 60, youGet: 554.9),
  InventoryItem(productId: '4', name: 'Handloom Cushion Cover - Mustard', sku: 'CSH-MST-16', qty: 3, selling: 299, charge: 20, youGet: 241.6),
  InventoryItem(productId: '5', name: 'Brass Diya Set - Set of 6', sku: 'DYA-BRS-6', qty: 0, selling: 449, charge: 50, youGet: 389.2),
  InventoryItem(productId: '6', name: 'Silk Dupatta - Gold', sku: 'DPT-GLD', qty: 54, selling: 599, charge: 40, youGet: 511.6),
];

final List<SupplyRequest> mockSupplyRequests = [
  SupplyRequest(
    number: 'SUP-000231',
    date: '19 Dec 2026',
    lines: const [
      SupplyLine(item: 'Bag seal', qty: 500),
      SupplyLine(item: 'Packing slip', qty: 300),
    ],
    totalAmount: 1850,
    status: 'Pending',
  ),
  SupplyRequest(
    number: 'SUP-000224',
    date: '14 Dec 2026',
    lines: const [
      SupplyLine(item: 'Poly bag 12x16', qty: 1000, sent: 600),
    ],
    totalAmount: 2400,
    status: 'AwaitingReceipt',
    messages: ['Admin: Sent from Pune center, 400 more by Friday.'],
  ),
  SupplyRequest(
    number: 'SUP-000209',
    date: '02 Dec 2026',
    lines: const [
      SupplyLine(item: 'Bubble wrap roll', qty: 10, sent: 10),
      SupplyLine(item: 'Tape 2 inch', qty: 24, sent: 24),
    ],
    totalAmount: 3120,
    status: 'Received',
    receivedOn: '08 Dec 2026',
  ),
  SupplyRequest(
    number: 'SUP-000198',
    date: '24 Nov 2026',
    lines: const [
      SupplyLine(item: 'Thermal label 4x6', qty: 2000),
    ],
    totalAmount: 5600,
    status: 'Rejected',
    messages: ['Admin: Use the label printer supplied at onboarding.'],
  ),
];

const List<StockRow> mockStockRows = [
  StockRow(date: '20 Dec 2026', item: 'Bag seal', opening: 120, cameIn: 0, used: 35),
  StockRow(date: '20 Dec 2026', item: 'Poly bag 12x16', opening: 340, cameIn: 600, used: 80),
  StockRow(date: '19 Dec 2026', item: 'Bag seal', opening: 150, cameIn: 0, used: 30),
  StockRow(date: '19 Dec 2026', item: 'Tape 2 inch', opening: 18, cameIn: 0, used: 2),
  StockRow(date: '08 Dec 2026', item: 'Bubble wrap roll', opening: 0, cameIn: 10, used: 1),
];
