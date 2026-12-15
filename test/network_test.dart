import 'dart:convert';
import 'dart:io';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:solevault/app/routes.dart';
import 'package:solevault/core/presentation/ui.dart';
import 'package:solevault/features/auth/domain/account.dart';
import 'package:solevault/features/auth/presentation/gate.dart';
import 'package:solevault/features/cart/domain/bag.dart';
import 'package:solevault/features/catalog/data/cloud_catalog.dart';
import 'package:solevault/features/catalog/data/product.dart';
import 'package:solevault/features/catalog/data/local_catalog.dart';
import 'package:solevault/features/catalog/presentation/cards.dart';
import 'package:solevault/features/catalog/presentation/feed.dart';
import 'package:solevault/features/profile/data/shop_repository.dart';
import 'flow_test.dart' show Memory;

final raw = File('assets/catalog.json').readAsStringSync();
const user = Account(id: 'demo', displayName: 'A', method: LoginMethod.guest);
const row = {
  'id': 88,
  'title': 'Jordan',
  'brand': 'Nike',
  'price': 149.99,
  'rating': 4.77,
  'description': 'Test',
  'images': [
    'https://example.org/1',
    'https://example.org/2',
    'https://example.org/3',
  ],
};
ShopCubit makeShop(Memory mem) => ShopCubit(
  LocalShop(mem),
  LocalCatalog(latency: Duration.zero, loader: () async => raw),
);

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  test('Price accepts integer or decimal and rejects NaN', () {
    expect(Product.fromJson(row).toSneaker().price, 74995);
    expect(Product.fromJson({...row, 'price': 100}).price, 100.0);
    expect(
      () => Product.fromJson({...row, 'price': double.nan}),
      throwsFormatException,
    );
    final one = (jsonDecode(raw) as List).first;
    one['price'] = one['price'].toDouble();
    expect(
      const CatalogCodec().decode(jsonEncode([one])).single.price,
      one['price'],
    );
  });
  test('Reject empty, malformed and duplicate results', () async {
    for (final body in [
      '{}',
      'bad',
      jsonEncode({'products': []}),
      jsonEncode({
        'products': [row, row],
      }),
    ]) {
      final api = CloudCatalog(
        MockClient((_) async => http.Response(body, 200)),
      );
      await expectLater(api.fetch(), throwsA(anything));
    }
  });
  test('Restored offline bag resolves a cloud SKU and stays private', () async {
    final mem = Memory(), shop = makeShop(mem);
    await shop.connect(user);
    await shop.mergeCloud([Product.fromJson(row)]);
    shop.add(
      BagItem(shoe: shop.state.shoe('dj88'), variantId: 'standard', size: 40),
    );
    await shop.patch({});
    await shop.close();
    final restored = makeShop(mem);
    await restored.connect(user);
    expect(restored.state.subtotal, 74995);
    await restored.connect(
      const Account(id: 'other', displayName: 'B', method: LoginMethod.guest),
    );
    expect(restored.state.lines, isEmpty);
    expect(restored.state.products.any((p) => p.id == 'dj88'), isFalse);
    await restored.close();
  });
  test('Only valid product links survive authentication once', () {
    final links = ProductRedirect();
    expect(
      links.resolve(Gate.loading, Uri.parse('narxoz://store/product/sv094')),
      '/splash',
    );
    expect(links.resolve(Gate.login, Uri.parse('/intro')), '/login');
    expect(links.resolve(Gate.member, Uri.parse('/login')), '/shoe/sv094');
    expect(links.resolve(Gate.member, Uri.parse('/login')), '/');
    expect(
      links.resolve(Gate.member, Uri.parse('narxoz://wrong/product/sv094')),
      '/',
    );
  });
  testWidgets('HTTP failure, retry, spinner and feed', (t) async {
    final shop = makeShop(Memory());
    final connect = shop.connect(user);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    await connect;
    int calls = 0;
    final client = MockClient((req) async {
      expect(req.url, CloudCatalog.endpoint);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      if (++calls == 1) return http.Response('offline', 503);
      return http.Response(
        jsonEncode({
          'products': [row],
        }),
        200,
      );
    });
    await t.pumpWidget(
      BlocProvider.value(
        value: shop,
        child: MaterialApp(
          theme: VaultTheme.build(Brightness.dark),
          home: FeedGate(createClient: () => client, child: const Text('Feed')),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump();
    await t.tap(find.text('Повторить'));
    await t.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump();
    expect(find.text('Feed'), findsOneWidget);
    expect(shop.state.shoe('dj88').price, 74995);
    await t.pumpWidget(const SizedBox());
    await shop.close();
  });
  testWidgets('Search publishes only the last value after 350 ms', (t) async {
    final shop = makeShop(Memory());
    final values = <String>[];
    await t.pumpWidget(
      BlocProvider.value(
        value: shop,
        child: MaterialApp(home: Scaffold(body: SearchBox(values.add))),
      ),
    );
    await t.enterText(find.byType(TextField), 'N');
    await t.pump(const Duration(milliseconds: 240));
    await t.enterText(find.byType(TextField), 'Nike');
    await t.pump(const Duration(milliseconds: 349));
    expect(values, isEmpty);
    await t.pump(const Duration(milliseconds: 1));
    expect(values, ['Nike']);
    await t.pumpWidget(const SizedBox());
    await shop.close();
  });
}
