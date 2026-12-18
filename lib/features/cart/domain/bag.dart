import '../../product/domain/sneaker.dart';

typedef LineId = ({String product, String variant, int size});

class BagItem {
  final Sneaker shoe;
  final String variantId;
  final int size, quantity;
  BagItem({
    required this.shoe,
    required this.variantId,
    required this.size,
    this.quantity = 1,
  }) {
    if (quantity < 1 || quantity > (color.stock[size] ?? 0)) {
      throw ArgumentError('Недостаточно товара');
    }
  }
  LineId get id => (product: shoe.id, variant: variantId, size: size);
  Colorway get color => shoe.variants.singleWhere((v) => v.id == variantId);
  int get amount => shoe.price * quantity;
  BagItem change({int? size, int? quantity}) => BagItem(
    shoe: shoe,
    variantId: variantId,
    size: size ?? this.size,
    quantity: quantity ?? this.quantity,
  );
}

enum Promo {
  sole10(10),
  welcome20(20);

  final int percent;
  const Promo(this.percent);
  static Promo? parse(String input) =>
      values.where((p) => p.name == input.trim().toLowerCase()).firstOrNull;
}

class Bag {
  final List<BagItem> items;
  final Promo? promo;
  Bag(Iterable<BagItem> lines, {this.promo})
    : items = List.unmodifiable(lines) {
    if (items.map((e) => e.id).toSet().length != items.length) {
      throw ArgumentError('Объедините одинаковые позиции');
    }
  }
  int get quantity => items.fold(0, (a, i) => a + i.quantity);
  int get subtotal => items.fold(0, (a, i) => a + i.amount);
  int get discount => (subtotal * (promo?.percent ?? 0) / 100).round();
  int get net => subtotal - discount;
}
