import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:solevault/app/sample_cubit.dart';
import 'package:solevault/features/catalog/data/local_catalog.dart';
import 'package:solevault/features/catalog/domain/catalog.dart';
import 'package:solevault/features/product/domain/sneaker.dart';
import 'package:solevault/features/cart/domain/bag.dart';
import 'package:solevault/features/checkout/domain/order.dart';
import 'package:solevault/theme/vault_theme.dart';
import 'package:solevault/theme/surfaces.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final raw = File('assets/catalog.json').readAsStringSync();
  final shoes = const CatalogCodec().decode(raw);
  LocalCatalog repo() =>
      LocalCatalog(latency: Duration.zero, loader: () async => raw);
  test('SKU, brands, categories, tags and media', () {
    expect(shoes.length, greaterThanOrEqualTo(60));
    expect(
      shoes.map((e) => e.brand).toSet(),
      containsAll([
        'Nike',
        'adidas',
        'PUMA',
        'New Balance',
        'Reebok',
        'Jordan',
        'ASICS',
        'Converse',
        'Vans',
        'Under Armour',
      ]),
    );
    expect(shoes.map((e) => e.category).toSet(), containsAll(Category.values));
    expect(shoes.map((e) => e.tag).toSet(), containsAll(Label.values));
    final photos = <Uri>{};
    for (final p in shoes) {
      expect(p.variants.length, greaterThanOrEqualTo(2));
      expect(p.rating.mean, inInclusiveRange(1, 5));
      expect(p.rating.total, greaterThan(0));
      expect(p.tag == Label.sale, p.discountPercent > 0);
      for (final v in p.variants) {
        expect(v.inStock, isTrue);
        expect(v.stock.values, contains(0));
        for (final u in v.photos) {
          expect(photos.add(u), isTrue);
        }
      }
    }
  });
  test('Catalog pages have no gaps or overlap', () async {
    final r = repo();
    int? offset = 0;
    final ids = <String>[];
    while (offset != null) {
      final page = await r.fetch(offset: offset, limit: 13);
      ids.addAll(page.items.map((p) => p.id));
      offset = page.nextOffset;
    }
    expect(ids, shoes.map((p) => p.id));
    expect((await r.fetch(offset: 500)).items, isEmpty);
    expect(await r.byId('missing'), isNull);
    expect(r.fetch(limit: 0), throwsArgumentError);
  });
  test('Color and size filters apply to the same SKU', () {
    final p = shoes.first;
    final v = p.variants.first;
    final absent = v.stock.entries.firstWhere((e) => e.value == 0).key;
    expect(CatalogQuery(tones: {v.tone}, sizes: {absent}).matches(p), isFalse);
    expect(
      CatalogQuery(
        tones: {v.tone},
        sizes: {v.stock.keys.firstWhere(v.available)},
      ).matches(p),
      isTrue,
    );
  });
  test('Price sorting and sale filtering', () async {
    final page = await repo().fetch(
      query: const CatalogQuery(onlySale: true, order: SortOrder.lowPrice),
    );
    expect(page.items, isNotEmpty);
    final prices = page.items.map((e) => e.price).toList();
    expect(prices, prices.toList()..sort());
    expect(page.items.every((p) => p.originalPrice > p.price), isTrue);
  });
  test('Broken response can be retried', () async {
    int n = 0;
    final r = LocalCatalog(
      latency: Duration.zero,
      loader: () async => n++ == 0 ? 'broken' : raw,
    );
    await expectLater(r.fetch(), throwsA(isA<CatalogFailure>()));
    expect((await r.fetch()).total, shoes.length);
  });
  test('Empty catalog state', () async {
    final c = SampleCubit(
      LocalCatalog(loader: () async => '[]', latency: Duration.zero),
    );
    await c.load();
    expect(c.state, isA<NoProducts>());
    await c.close();
  });
  test('Changing color and product resets the frame', () async {
    final c = SampleCubit(repo());
    await c.load();
    c.turn(2);
    c.recolor(1);
    expect((c.state as Selection).photo, 0);
    c.step(-1);
    expect((c.state as Selection).index, shoes.length - 1);
    c.step(1);
    expect((c.state as Selection).variant, 0);
    await c.close();
  });
  test('Stock, pricing, promo and shipping rules', () {
    final p = shoes.first;
    final v = p.variants.first;
    final line = BagItem(
      shoe: p,
      variantId: v.id,
      size: v.stock.keys.firstWhere(v.available),
    );
    expect(() => line.change(quantity: 99), throwsArgumentError);
    expect(() => Bag([line, line]), throwsArgumentError);
    expect(Bag([line], promo: Promo.parse('sole10')).net, 58410);
    expect(Bag([line], promo: Promo.parse('WELCOME20')).net, 51920);
    expect(Delivery.courier.cost(100000), 0);
    expect(Delivery.express.cost(100000), 3990);
    expect(Delivery.pickup.cost(100), 0);
  });
  testWidgets('Material 3, local fonts and theme contrast', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    for (final mode in Brightness.values) {
      final theme = VaultTheme.build(mode);
      final p = theme.extension<VaultPalette>()!;
      final x = p.accent.computeLuminance(), y = p.onAccent.computeLuminance();
      expect(
        x > y ? (x + .05) / (y + .05) : (y + .05) / (x + .05),
        greaterThan(4.5),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Atmosphere(
              child: Center(
                child: Glass(child: Text('SoleVault · Алматы · Ә')),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        await GoogleFonts.pendingFonts();
      });
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
