import '../../cart/domain/bag.dart';

class Address {
  final String id;
  final String city;
  final String street;
  final String recipient;
  final String phone;
  final String? apartment;
  final String? notes;

  const Address({
    required this.id,
    required this.city,
    required this.street,
    required this.recipient,
    required this.phone,
    this.apartment,
    this.notes,
  });
}

enum Delivery {
  courier(1990, 2, 4),
  pickup(0, 1, 3),
  express(3990, 0, 1);

  const Delivery(this.fee, this.minDays, this.maxDays);

  final int fee;
  final int minDays;
  final int maxDays;

  static const int freeAt = 100000;

  int cost(int net) {
    return this == courier && net >= freeAt ? 0 : fee;
  }
}

enum PaymentMethod { card, kaspi, applePay, cash }

enum Network { visa, mastercard }

class SavedCard {
  final String token;
  final String lastFour;
  final Network network;

  SavedCard({
    required this.token,
    required this.lastFour,
    required this.network,
  }) {
    if (token.isEmpty || !RegExp(r'^\d{4}$').hasMatch(lastFour)) {
      throw ArgumentError('Неверная маска карты');
    }
  }
}

enum OrderStatus { confirmed, packing, inTransit, delivered, cancelled }

typedef TrackingEvent = ({OrderStatus status, DateTime time});

class OrderLine {
  final LineId id;
  final String brand;
  final String model;
  final String color;
  final Uri photo;
  final int unitPrice;
  final int quantity;

  const OrderLine({
    required this.id,
    required this.brand,
    required this.model,
    required this.color,
    required this.photo,
    required this.unitPrice,
    required this.quantity,
  });

  factory OrderLine.freeze(BagItem item) {
    return OrderLine(
      id: item.id,
      brand: item.shoe.brand,
      model: item.shoe.model,
      color: item.color.name,
      photo: item.color.photos.first,
      unitPrice: item.shoe.price,
      quantity: item.quantity,
    );
  }
}

class Order {
  final String number;
  final String ownerId;
  final Address address;
  final Delivery delivery;
  final PaymentMethod method;
  final int shipping;
  final int discount;

  final List<OrderLine> lines;
  final List<TrackingEvent> events;

  Order({
    required this.number,
    required this.ownerId,
    required this.address,
    required this.delivery,
    required this.method,
    required this.shipping,
    required this.discount,
    required Iterable<OrderLine> lines,
    required Iterable<TrackingEvent> events,
  }) : lines = List.unmodifiable(lines),
       events = List.unmodifiable(events) {
    if (this.lines.isEmpty ||
        this.events.isEmpty ||
        shipping < 0 ||
        discount < 0 ||
        discount > subtotal) {
      throw ArgumentError('Проверьте заказ');
    }
  }

  OrderStatus get status => events.last.status;

  int get subtotal {
    return lines.fold<int>(
      0,
      (sum, item) => sum + item.unitPrice * item.quantity,
    );
  }

  int get total => subtotal - discount + shipping;
}
