enum Category { running, basketball, lifestyle, skate, limited }

enum Label {
  fresh('New'),
  hot('Hot'),
  limited('Limited'),
  sale('Sale');

  const Label(this.title);
  final String title;
}

enum Tone {
  black(0xff242533),
  white(0xfffafafa),
  grey(0xff939ba8),
  cream(0xffefdfc0),
  green(0xff459d67),
  blue(0xff4777ee),
  orange(0xfff2803d),
  red(0xffce2944),
  brown(0xff815434),
  yellow(0xffebc938),
  pink(0xffea80b0),
  purple(0xff8558c3),
  gold(0xffc79f52);

  const Tone(this.argb);
  final int argb;
}

class Rating {
  final List<int> counts;
  Rating(Iterable<int> histogram) : counts = List.unmodifiable(histogram) {
    if (counts.length != 5 || counts.any((v) => v < 0)) {
      throw ArgumentError('Нужны пять неотрицательных значений');
    }
  }
  int get total => counts.fold(0, (s, n) => s + n);
  double get mean => total == 0
      ? 0
      : counts.indexed.fold<int>(0, (s, e) => s + (e.$1 + 1) * e.$2) / total;
  Rating add(int stars) {
    if (stars < 1 || stars > 5) throw RangeError.range(stars, 1, 5);
    final updated = counts.toList();
    updated[stars - 1]++;
    return Rating(updated);
  }
}

class Colorway {
  final String id, name;
  final Tone tone;
  final Map<int, int> stock;
  final List<Uri> photos;
  Colorway({
    required this.id,
    required this.name,
    required this.tone,
    required Map<int, int> stock,
    required List<Uri> photos,
  }) : stock = Map.unmodifiable(stock),
       photos = List.unmodifiable(photos) {
    if (id.isEmpty ||
        name.trim().isEmpty ||
        stock.isEmpty ||
        stock.entries.any((e) => e.key <= 0 || e.value < 0)) {
      throw ArgumentError('Некорректный остаток или цвет');
    }
    if (photos.toSet().length < 3 ||
        photos.any((p) => p.scheme != 'https' || p.host.isEmpty)) {
      throw ArgumentError('Нужны три разных HTTPS-фото');
    }
  }
  bool available(int size) => (stock[size] ?? 0) > 0;
  bool get inStock => stock.values.any((n) => n > 0);
}

class Sneaker {
  final String id, brand, model, description;
  final Category category;
  final Label tag;
  // Целые тенге, округление применяется один раз при расчёте скидки.
  final int price, originalPrice;
  final Rating rating;
  final List<Colorway> variants;
  Sneaker({
    required this.id,
    required this.brand,
    required this.model,
    required this.category,
    required this.tag,
    required this.description,
    required this.price,
    required this.originalPrice,
    required this.rating,
    required List<Colorway> variants,
  }) : variants = List.unmodifiable(variants) {
    if ([id, brand, model, description].any((s) => s.trim().isEmpty) ||
        price <= 0 ||
        originalPrice < price) {
      throw ArgumentError('Некорректное описание или цена');
    }
    if (variants.isEmpty ||
        variants.map((v) => v.id).toSet().length != variants.length) {
      throw ArgumentError('Проверьте расцветки');
    }
  }
  int get discountPercent =>
      ((originalPrice - price) * 100 / originalPrice).round();
  String get title => model.toLowerCase().contains(brand.toLowerCase())
      ? model
      : '$brand $model';
}
