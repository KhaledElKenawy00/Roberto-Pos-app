import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/data/hive_database.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../data/models/transaction_log_model.dart';

class TransactionLogsPage extends StatefulWidget {
  const TransactionLogsPage({super.key});

  @override
  State<TransactionLogsPage> createState() => _TransactionLogsPageState();
}

class _TransactionLogsPageState extends State<TransactionLogsPage> {
  List<TransactionLogModel> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  void _loadLogs() {
    final box = HiveDatabase.transactionBox;
    final values = box.values.toList().cast<TransactionLogModel>();
    values.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    setState(() => _logs = values);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل العمليات'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _logs.isEmpty
          ? const Center(child: Text('لا توجد عمليات بعد'))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final log = _logs[index];
                return ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  title: Text(MoneyFormatter.egp(log.finalAmount)),
                  subtitle: Text(DateFormat('yyyy-MM-dd – HH:mm', 'ar_EG')
                      .format(log.timestamp)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showDetails(context, log),
                );
              },
            ),
    );
  }

  void _showDetails(BuildContext context, TransactionLogModel log) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('عملية ${log.id}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'التاريخ: ${DateFormat('yyyy-MM-dd – HH:mm', 'ar_EG').format(log.timestamp)}'),
                const SizedBox(height: 8),
                Text(
                    'الإجمالي قبل الربح: ${MoneyFormatter.egp(log.totalCostBeforeProfit)}'),
                Text('نسريات: ${MoneyFormatter.egp(log.expenses)}'),
                Text('الربح: ${MoneyFormatter.egp(log.profitAmount)}'),
                const SizedBox(height: 8),
                const Text('التفاصيل:'),
                const SizedBox(height: 6),
                Text(log.details.toString()),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('إغلاق')),
          ],
        );
      },
    );
  }
}
