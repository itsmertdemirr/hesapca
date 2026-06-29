import 'package:intl/intl.dart';

final _currency = NumberFormat.currency(
  locale: 'tr_TR',
  symbol: '₺',
  decimalDigits: 2,
);

String formatMoney(int cents) {
  final absolute = _currency.format(cents.abs() / 100);
  return cents < 0 ? '−$absolute' : absolute;
}

int parseMoneyToCents(String value) {
  var normalized = value
      .trim()
      .replaceAll('−', '-')
      .replaceAll(RegExp(r'[^0-9,.-]'), '');
  if (normalized.isEmpty || normalized == '-') return 0;

  final lastComma = normalized.lastIndexOf(',');
  final lastDot = normalized.lastIndexOf('.');

  if (lastComma >= 0 && lastDot >= 0) {
    if (lastComma > lastDot) {
      normalized = normalized.replaceAll('.', '').replaceAll(',', '.');
    } else {
      normalized = normalized.replaceAll(',', '');
    }
  } else if (lastComma >= 0) {
    normalized = normalized.replaceAll(',', '.');
  }

  final number = double.tryParse(normalized);
  if (number == null || !number.isFinite) return 0;
  return (number * 100).round();
}

String centsToInput(int cents) =>
    (cents / 100).toStringAsFixed(2).replaceAll('.', ',');

String formatCompactMoney(int cents) {
  final value = cents / 100;
  final compact = NumberFormat.compactCurrency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 1,
  ).format(value.abs());
  return cents < 0 ? '−$compact' : compact;
}
