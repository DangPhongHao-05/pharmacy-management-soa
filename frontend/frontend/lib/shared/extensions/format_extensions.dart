import 'package:intl/intl.dart';

extension CurrencyFormatX on num {
  String toVnd() {
    final formatter = NumberFormat.currency(
      locale: 'vi_VN',
      symbol: '₫',
      decimalDigits: 0,
    );
    return formatter.format(this);
  }
}

extension DateFormatX on DateTime {
  String toDdMmYyyy() => DateFormat('dd/MM/yyyy').format(this);
  String toDdMmYyyyHm() => DateFormat('dd/MM/yyyy HH:mm').format(this);
  String toDateTimeShort() => DateFormat('dd/MM/yyyy HH:mm').format(this);
  String toIsoDateOnly() => DateFormat('yyyy-MM-dd').format(this);
}
