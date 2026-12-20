import 'package:intl/intl.dart';

class Formatters {
  const Formatters._();

  static final NumberFormat _money =
      NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0);
  static final DateFormat _day = DateFormat('EEE, d MMM');
  static final DateFormat _month = DateFormat('MMMM yyyy');

  static String money(double amount) => _money.format(amount);

  static String day(DateTime date) => _day.format(date);

  static String month(DateTime date) => _month.format(date);
}
