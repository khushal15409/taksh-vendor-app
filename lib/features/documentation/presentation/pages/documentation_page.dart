import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';

class _DocSection {
  const _DocSection(this.title, this.icon, this.intro, this.points);
  final String title;
  final IconData icon;
  final String intro;
  final List<String> points;
}

const List<String> _tabs = ['Overview', 'Vendor panel', 'Salesman panel'];

const List<_DocSection> _overview = [
  _DocSection(
    'How this panel works',
    Icons.info_outline,
    'Everything you can do here, and what happens after you do it: listing a product, accepting an order, handing the parcel over, and getting paid.',
    [
      'Vendor panel: your shop, products, orders, parcels and payouts.',
      'Taksh admin: approves your shop and your products, sets the charges, and pays your invoices.',
      'Delivery network: collects from you, carries the parcel, and delivers it to the customer.',
    ],
  ),
  _DocSection(
    'The life of an order',
    Icons.assignment_outlined,
    'From a customer tapping buy to the money reaching your wallet. The middle steps are yours.',
    [
      'Placed: the customer orders in the app.',
      'You accept: under Orders Received.',
      'Ready to ship: add photos and print the label here.',
      'Collected: you are paid here, when the parcel reaches the first collection centre, not when the customer receives it.',
      'Delivered: to the customer.',
      'Wallet: the amount becomes withdrawable.',
      'A 30 minute order skips the network entirely and goes to a quick centre near your shop.',
    ],
  ),
  _DocSection(
    'How your parcel reaches the customer',
    Icons.local_shipping_outlined,
    'Standard orders travel through the Taksh delivery network.',
    [
      'A rider collects the parcel from your shop after you mark it ready to ship.',
      'It goes to the first collection centre, then to the customer city hub.',
      'The last-mile rider delivers it and the customer confirms with an OTP.',
    ],
  ),
  _DocSection(
    'What is taken out of a sale',
    Icons.percent,
    'The price you set already includes GST. Nothing is added on top of your selling price; everything below comes out of it.',
    [
      'GST: split back out of your price using the slab you chose on the product.',
      'Taksh charge: the platform cut. One amount for cheaper items, another for dearer ones.',
      'Gateway fee: what the payment provider takes, plus GST on that fee.',
      'TCS / TDS / GST held: tax held back on your behalf. TDS only starts once your sales cross the yearly limit.',
      'Return charge: charged only if the parcel comes back to you.',
      'Earnings appear under Not invoiced yet first. Taksh then raises the invoice, the amount moves into your Wallet, and you can request a withdrawal.',
    ],
  ),
];

const List<_DocSection> _vendor = [
  _DocSection(
    'Your menu',
    Icons.menu,
    'What each item in the side menu is for.',
    [
      'Dashboard and KPI Dashboard: sales, orders and performance at a glance.',
      'Products, Attributes, Inventory, Supplies: your catalogue and stock.',
      'Order History, Return Orders, Reviews: everything after a customer buys.',
      'Wallet and Bank Details: earnings, withdrawals and the account you are paid into.',
      'Settings, Support, Documentation, Sub Users: shop profile, help and staff logins.',
    ],
  ),
  _DocSection(
    'Getting your shop live',
    Icons.storefront_outlined,
    'Admin must approve your shop before customers can see it.',
    [
      'Complete the supplier, GST and PAN details under Settings.',
      'Add your bank details under Bank Details.',
      'Wait for the approval message, then add your first product.',
    ],
  ),
  _DocSection(
    'Listing a product',
    Icons.add_box_outlined,
    'What the form asks, and three switches that each mean something different.',
    [
      'Name, category, brand, description, HSN and GST slab.',
      'Price, MRP, stock and images (at least one clear photo).',
      'Active: you want the product sold. Standard: available for normal delivery. 30 min: available for quick delivery.',
    ],
  ),
  _DocSection(
    'From order to payout',
    Icons.payments_outlined,
    'Accept the order, pack it, print the label and hand it to the rider.',
    [
      'Orders Received: accept or reject within the time shown.',
      'Ready to ship: add photos of the packed parcel and print the label.',
      'Once collected the earning shows as Pending in your Wallet until the return window ends, then it is paid and you can withdraw.',
    ],
  ),
  _DocSection(
    'When something comes back',
    Icons.keyboard_return,
    'Returns are shown under Return Orders.',
    [
      'Check the photos and reason the customer gave.',
      'If the parcel reaches you in good condition the return charge is not applied.',
      'Raise a support ticket if you disagree with a return decision.',
    ],
  ),
];

const List<_DocSection> _salesman = [
  _DocSection(
    'For salesmen',
    Icons.badge_outlined,
    'Salesmen sign in to this same panel with their own login.',
    [
      'You see only the shops you signed up.',
      'Your commission shows once the shop receives its first payout.',
    ],
  ),
  _DocSection(
    'Signing up a shop',
    Icons.person_add_alt_outlined,
    'Register a new vendor from your login.',
    [
      'Enter the owner name, mobile number and shop address.',
      'Upload GST and PAN documents, then submit for admin approval.',
      'The vendor receives an OTP to set their password.',
    ],
  ),
];

class DocumentationPage extends StatefulWidget {
  const DocumentationPage({super.key});

  @override
  State<DocumentationPage> createState() => _DocumentationPageState();
}

class _DocumentationPageState extends State<DocumentationPage> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final sections = tab == 0 ? _overview : (tab == 1 ? _vendor : _salesman);
    return TkScaffold(
      title: 'Documentation',
      route: AppRoutes.documentation,
      isRoot: true,
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: AppColors.slate900, borderRadius: BorderRadius.circular(16)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('How this panel works', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
                SizedBox(height: 6),
                Text(
                  'Everything you can do here, and what happens after you do it. The last tab is for salesmen.',
                  style: TextStyle(fontSize: 13, color: Colors.white70, height: 1.4),
                ),
              ],
            ),
          ),
          TkTabPills(labels: _tabs, selected: tab, onChanged: (i) => setState(() => tab = i)),
          const SizedBox(height: 12),
          for (var i = 0; i < sections.length; i++)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _Collapsible(key: ValueKey('$tab-$i'), section: sections[i], initiallyOpen: i == 0),
            ),
        ],
      ),
    );
  }
}

class _Collapsible extends StatelessWidget {
  const _Collapsible({super.key, required this.section, required this.initiallyOpen});
  final _DocSection section;
  final bool initiallyOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyOpen,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
            child: Icon(section.icon, size: 18, color: AppColors.primary),
          ),
          title: Text(section.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          children: [
            Text(section.intro, style: const TextStyle(fontSize: 13, color: AppColors.textBody, height: 1.5)),
            const SizedBox(height: 10),
            for (final p in section.points)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Icon(Icons.circle, size: 6, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(p, style: const TextStyle(fontSize: 13, color: AppColors.textBody, height: 1.5))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
