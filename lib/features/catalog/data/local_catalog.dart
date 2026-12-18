import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import '../../product/domain/sneaker.dart';
import '../domain/catalog.dart';

typedef Json = Map<String, dynamic>;

class CatalogCodec {
  const CatalogCodec();
  Colorway _variant(Json m) => Colorway(
    id: m['id'] as String,
    name: m['name'] as String,
    tone: Tone.values.byName(m['tone'] as String),
    stock: (m['stock'] as Json).map((k, v) => MapEntry(int.parse(k), v as int)),
    photos: (m['photos'] as List).cast<String>().map(Uri.parse).toList(),
  );
  int _tenge(Object? value) {
    final amount = (value as num).toDouble();
    if (!amount.isFinite || amount != amount.truncateToDouble()) {
      throw const FormatException('Expected whole tenge');
    }
    return amount.toInt();
  }

  Sneaker _product(Json m) => Sneaker(
    id: m['id'] as String,
    brand: m['brand'] as String,
    model: m['model'] as String,
    description: m['description'] as String,
    category: Category.values.byName(m['category'] as String),
    tag: Label.values.singleWhere((t) => t.title == m['tag']),
    price: _tenge(m['price']),
    originalPrice: _tenge(m['originalPrice']),
    rating: Rating((m['stars'] as List).cast<int>()),
    variants: (m['variants'] as List).cast<Json>().map(_variant).toList(),
  );
  List<Sneaker> decode(String text) {
    final result = (jsonDecode(text) as List)
        .cast<Json>()
        .map(_product)
        .toList();
    if (result.map((p) => p.id).toSet().length != result.length) {
      throw const FormatException('Повтор SKU');
    }
    return List.unmodifiable(result);
  }
}

class LocalCatalog implements CatalogRepository {
  final Duration latency;
  final Future<String> Function() read;
  Future<List<Sneaker>>? _cache;
  LocalCatalog({
    this.latency = const Duration(milliseconds: 420),
    Future<String> Function()? loader,
  }) : read = loader ?? _asset;
  static Future<String> _asset() =>
      rootBundle.loadString('assets/catalog.json');
  Future<List<Sneaker>> _load() async {
    try {
      return const CatalogCodec().decode(await read());
    } catch (e) {
      _cache = null;
      throw CatalogFailure('Не удалось загрузить коллекцию', e);
    }
  }

  Future<List<Sneaker>> _all() async {
    await Future<void>.delayed(latency);
    return _cache ??= Future.microtask(_load);
  }

  @override
  Future<Sneaker?> byId(String id) async =>
      (await _all()).where((s) => s.id == id).firstOrNull;
  @override
  Future<CatalogPage> fetch({
    CatalogQuery query = const CatalogQuery(),
    int offset = 0,
    int limit = 16,
  }) async {
    if (offset < 0 || limit <= 0 || limit > 100) {
      throw ArgumentError('Недопустимые границы страницы');
    }
    final matches = (await _all()).where(query.matches).toList();
    if (query.order != SortOrder.featured) {
      matches.sort((a, b) {
        final result = switch (query.order) {
          SortOrder.lowPrice => a.price.compareTo(b.price),
          SortOrder.highPrice => b.price.compareTo(a.price),
          SortOrder.topRated => b.rating.mean.compareTo(a.rating.mean),
          SortOrder.featured => 0,
        };
        return result == 0 ? a.id.compareTo(b.id) : result;
      });
    }
    final end = min(matches.length, offset + limit);
    return CatalogPage(
      matches.sublist(min(offset, end), end),
      matches.length,
      end < matches.length ? end : null,
    );
  }
}
