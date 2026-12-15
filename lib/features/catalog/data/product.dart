import '../../product/domain/sneaker.dart';

/// Wire format for the DummyJSON footwear collection. Prices are in USD.
class Product {
  final int id;
  final String title, brand, description;
  final double price, rating;
  final List<String> images;
  const Product._(
    this.id,
    this.title,
    this.brand,
    this.description,
    this.price,
    this.rating,
    this.images,
  );
  factory Product.fromJson(Map<String, dynamic> json) {
    final price = (json['price'] as num).toDouble();
    final rating = (json['rating'] as num).toDouble();
    final id = json['id'] as int;
    if (id <= 0 ||
        !price.isFinite ||
        price <= 0 ||
        price > 1000000 ||
        !rating.isFinite ||
        rating < 0 ||
        rating > 5) {
      throw const FormatException('Invalid product values');
    }
    return Product._(
      id,
      json['title'] as String,
      json['brand'] as String,
      json['description'] as String,
      price,
      rating,
      List<String>.unmodifiable(json['images'] as List),
    );
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'brand': brand,
    'description': description,
    'price': price,
    'rating': rating,
    'images': images,
  };

  Sneaker toSneaker() {
    final amount = (price * 500).round();
    // Approximate the API mean with a synthetic histogram for demo reviews.
    final score = (rating * 100).round().clamp(100, 500);
    final bins = List.filled(5, 0);
    bins[score ~/ 100 - 1] = 100 - score % 100;
    if (score % 100 != 0) bins[score ~/ 100] = score % 100;
    final tone = title.toLowerCase().contains('red') ? Tone.red : Tone.white;
    return Sneaker(
      id: 'dj$id',
      brand: brand,
      model: title,
      description: description,
      category: title.contains('Jordan')
          ? Category.basketball
          : Category.lifestyle,
      tag: Label.fresh,
      price: amount,
      originalPrice: amount,
      rating: Rating(bins),
      variants: [
        Colorway(
          id: 'standard',
          name: tone.name,
          tone: tone,
          stock: const {38: 2, 39: 1, 40: 3, 41: 2, 42: 1, 43: 2, 44: 0},
          photos: images.map(Uri.parse).toList(),
        ),
      ],
    );
  }
}
