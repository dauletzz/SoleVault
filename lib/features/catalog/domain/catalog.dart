import '../../product/domain/sneaker.dart';

enum SortOrder { featured, lowPrice, highPrice, topRated }

class CatalogQuery {
  final String search;
  final Set<String> brands;
  final Set<Category> categories;
  final Set<Tone> tones;
  final Set<int> sizes;
  final int minPrice, maxPrice;
  final bool onlySale;
  final SortOrder order;
  const CatalogQuery({
    this.search = '',
    this.brands = const {},
    this.categories = const {},
    this.tones = const {},
    this.sizes = const {},
    this.minPrice = 0,
    this.maxPrice = 10000000,
    this.onlySale = false,
    this.order = SortOrder.featured,
  });
  bool matches(Sneaker shoe) {
    if (!shoe.title.toLowerCase().contains(search.trim().toLowerCase())) {
      return false;
    }
    if (brands.isNotEmpty && !brands.contains(shoe.brand)) return false;
    if (categories.isNotEmpty && !categories.contains(shoe.category)) {
      return false;
    }
    if (shoe.price < minPrice ||
        shoe.price > maxPrice ||
        onlySale && shoe.discountPercent == 0) {
      return false;
    }
    // Выбранный размер должен быть доступен именно в подходящей расцветке.
    return shoe.variants.any(
      (v) =>
          (tones.isEmpty || tones.contains(v.tone)) &&
          (sizes.isEmpty ? v.inStock : sizes.any(v.available)),
    );
  }
}

class CatalogPage {
  final List<Sneaker> items;
  final int total;
  final int? nextOffset;
  CatalogPage(List<Sneaker> values, this.total, this.nextOffset)
    : items = List.unmodifiable(values);
}

abstract interface class CatalogRepository {
  Future<CatalogPage> fetch({
    CatalogQuery query = const CatalogQuery(),
    int offset = 0,
    int limit = 16,
  });
  Future<Sneaker?> byId(String id);
}

class CatalogFailure implements Exception {
  final String message;
  final Object cause;
  const CatalogFailure(this.message, this.cause);
  @override
  String toString() => message;
}
