import 'package:intl/intl.dart';

class MoneyFormatter {
  static final NumberFormat _egp = NumberFormat.currency(
    locale: 'ar_EG',
    symbol: 'ج.م',
    decimalDigits: 2,
  );

  static String egp(num value) => _egp.format(value);
}
