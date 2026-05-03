import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/data/hive_database.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../data/models/transaction_log_model.dart';

class SalesSummaryPage extends StatefulWidget {
  const SalesSummaryPage({super.key});

  @override
  State<SalesSummaryPage> createState() => _SalesSummaryPageState();
}

class _SalesSummaryPageState extends State<SalesSummaryPage> {
  List<TransactionLogModel> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  void _loadLogs() {
    final values =
        HiveDatabase.transactionBox.values.toList().cast<TransactionLogModel>();
    values.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() => _logs = values);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monthStart = DateTime(now.year, now.month, 1);

    final todayLogs =
        _logs.where((log) => _isSameDay(log.timestamp, today)).toList();
    final monthLogs =
        _logs.where((log) => !log.timestamp.isBefore(monthStart)).toList();

    final todayProfit = _sumProfit(todayLogs);
    final monthProfit = _sumProfit(monthLogs);
    final todayOrders = todayLogs.length;
    final monthOrders = monthLogs.length;
    final monthSales = _sumSales(monthLogs);
    final monthExpenses = _sumExpenses(monthLogs);
    final soldQuantities = _aggregateSoldItems(monthLogs);
    final totalUnitsSold =
        soldQuantities.values.fold<int>(0, (sum, qty) => sum + qty);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إحصائيات المبيعات'),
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
            onPressed: _loadLogs,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => _loadLogs(),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SummaryCard(
                title: 'إجمالي ربح اليوم',
                value: MoneyFormatter.egp(todayProfit),
                icon: Icons.today),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'إجمالي ربح الشهر',
                value: MoneyFormatter.egp(monthProfit),
                icon: Icons.calendar_month),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'طلبات اليوم',
                value: '$todayOrders',
                icon: Icons.receipt_long),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'طلبات الشهر',
                value: '$monthOrders',
                icon: Icons.list_alt),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'مبيعات الشهر',
                value: MoneyFormatter.egp(monthSales),
                icon: Icons.payments),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'مصروفات الشهر',
                value: MoneyFormatter.egp(monthExpenses),
                icon: Icons.payments_outlined),
            const SizedBox(height: 12),
            _SummaryCard(
                title: 'الوحدات المباعة هذا الشهر',
                value: '$totalUnitsSold',
                icon: Icons.shopping_cart_checkout),
            const SizedBox(height: 20),
            const Text('الأصناف المباعة هذا الشهر',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (soldQuantities.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('لا توجد مبيعات بعد')),
              )
            else
              ...soldQuantities.entries.map((entry) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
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
                          color: Theme.of(context)
                              .primaryColor
                              .withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.sell,
                            color: Theme.of(context).primaryColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(entry.key,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text('${entry.value}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  double _sumProfit(List<TransactionLogModel> logs) =>
      logs.fold<double>(0, (sum, log) => sum + log.profitAmount);

  double _sumSales(List<TransactionLogModel> logs) =>
      logs.fold<double>(0, (sum, log) => sum + log.finalAmount);

  double _sumExpenses(List<TransactionLogModel> logs) =>
      logs.fold<double>(0, (sum, log) => sum + log.expenses);

  bool _isSameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  Map<String, int> _aggregateSoldItems(List<TransactionLogModel> logs) {
    final sold = <String, int>{};
    for (final log in logs) {
      final items = log.details['items'];
      if (items is! List) continue;
      for (final item in items) {
        if (item is! Map) continue;
        final name = item['name']?.toString() ?? 'غير معروف';
        final qty = (item['qty'] as num?)?.toInt() ?? 0;
        sold[name] = (sold[name] ?? 0) + qty;
      }
    }
    final entries = sold.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(entries);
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
