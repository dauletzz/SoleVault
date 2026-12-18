import 'dart:math';
import '../domain/order.dart';

Network? networkOf(String value) {
  final n = value.replaceAll(' ', '');
  if (n.startsWith('4')) return Network.visa;
  if (n.length >= 4) {
    final b = int.tryParse(n.substring(0, 4)) ?? 0;
    if (b >= 5100 && b <= 5599 || b >= 2221 && b <= 2720) {
      return Network.mastercard;
    }
  }
  return null;
}

bool validCard(String value) {
  final digits = value.replaceAll(' ', '');
  if (!RegExp(r'^\d{16}$').hasMatch(digits) || networkOf(digits) == null) {
    return false;
  }
  var sum = 0;
  for (var i = 0; i < 16; i++) {
    var n = int.parse(digits[i]);
    if (i.isEven) n *= 2;
    sum += n > 9 ? n - 9 : n;
  }
  return sum % 10 == 0;
}

bool validExpiry(String value, DateTime now) {
  if (!RegExp(r'^(0[1-9]|1[0-2])/\d{2}$').hasMatch(value)) return false;
  final parts = value.split('/');
  return DateTime(
    2000 + int.parse(parts.last),
    int.parse(parts.first) + 1,
  ).isAfter(now);
}

abstract interface class Gateway {
  Future<bool> authorize(PaymentMethod method, int amount);
}

class Sandbox implements Gateway {
  final Random random;
  Sandbox({Random? random}) : random = random ?? Random();
  @override
  Future<bool> authorize(PaymentMethod method, int amount) async {
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    return amount > 0 &&
        (method == PaymentMethod.cash || random.nextInt(8) != 0);
  }
}
