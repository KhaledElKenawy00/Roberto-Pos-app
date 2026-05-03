import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/hive_database.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../data/models/inventory_item_model.dart';

class StockRemainderPage extends StatefulWidget {
  const StockRemainderPage({super.key});

  @override
  State<StockRemainderPage> createState() => _StockRemainderPageState();
}

class _StockRemainderPageState extends State<StockRemainderPage> {
  List<InventoryItemModel> _items = [];

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  void _loadItems() {
    final values =
        HiveDatabase.inventoryBox.values.toList().cast<InventoryItemModel>();
    values.sort((a, b) => a.category.compareTo(b.category));
    setState(() => _items = values);
  }

  @override
  Widget build(BuildContext context) {
    final totalItems = _items.length;
    final lowStock = _items.where((item) => item.quantity <= 5).length;
    final totalValue = _items.fold<double>(
        0, (sum, item) => sum + (item.quantity * item.pricePerUnit));

    return Scaffold(
      appBar: AppBar(
        title: const Text('المتبقي في المخزون'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadItems,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadItems(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
              title: 'عدد الأصناف',
              value: '$totalItems',
              icon: Icons.inventory_2,
            ),
            const SizedBox(height: 12),
            _SummaryCard(
              title: 'الأصناف قليلة المخزون',
              value: '$lowStock',
              icon: Icons.warning_amber_rounded,
            ),
            const SizedBox(height: 12),
            _SummaryCard(
              title: 'قيمة المخزون الحالية',
              value: MoneyFormatter.egp(totalValue),
              icon: Icons.summarize,
            ),
            const SizedBox(height: 20),
            const Text(
              'تفاصيل المتبقي',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (_items.isEmpty)
              const Center(
                  child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('لا يوجد أصناف في المخزون')))
            else
              ..._items.map((item) {
                final isLow = item.quantity <= 5;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: isLow
                            ? Colors.orange.shade200
                            : Colors.grey.shade200),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isLow
                              ? Colors.orange.shade50
                              : Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _iconForCategory(item.category),
                          color: isLow
                              ? Colors.orange
                              : Theme.of(context).primaryColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15)),
                            const SizedBox(height: 4),
                            Text(
                                '${item.category} • ${item.quantity.toStringAsFixed(3)} ${item.unit}'),
                            if (item.capacityMl != null && item.capacityMl! > 0)
                              Text(
                                  'السعة: ${item.capacityMl!.toStringAsFixed(0)} مل'),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(MoneyFormatter.egp(item.pricePerUnit),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(isLow ? 'منخفض' : 'مستقر',
                              style: TextStyle(
                                  color: isLow ? Colors.orange : Colors.green)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'alcohol':
        return Icons.science;
      case 'bottle':
        return Icons.local_drink;
      case 'packaging':
        return Icons.inventory_2_outlined;
      case 'oil':
        return Icons.water_drop;
      default:
        return Icons.inventory_2;
    }
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _SummaryCard(
      {required this.title, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: Theme.of(context).primaryColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
