import 'package:flutter_test/flutter_test.dart';
import 'package:hesapca/src/core/money.dart';

void main() {
  group('Turkish money input', () {
    test('parses comma decimal input', () {
      expect(parseMoneyToCents('1.234,56'), 123456);
      expect(parseMoneyToCents('12,50'), 1250);
    });

    test('parses dot decimal input from legacy forms', () {
      expect(parseMoneyToCents('12.50'), 1250);
    });

    test('parses negative balances', () {
      expect(parseMoneyToCents('-7250,25'), -725025);
      expect(parseMoneyToCents('−₺7.250,25'), -725025);
    });

    test('formats editable values with Turkish decimal comma', () {
      expect(centsToInput(1250), '12,50');
      expect(centsToInput(-725025), '-7250,25');
    });
  });
}
