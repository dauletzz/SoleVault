import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:solevault/core/presentation/ui.dart';
import 'package:solevault/core/data/vault.dart';
import 'package:solevault/features/auth/domain/account.dart';
import 'package:solevault/features/auth/domain/auth_repository.dart';
import 'package:solevault/features/auth/data/local_auth.dart';
import 'package:solevault/features/auth/presentation/gate.dart';
import 'package:solevault/features/catalog/data/local_catalog.dart';
import 'package:solevault/features/cart/domain/bag.dart';
import 'package:solevault/features/checkout/data/payment.dart';
import 'package:solevault/features/checkout/domain/order.dart';
import 'package:solevault/features/profile/data/shop_repository.dart';
import 'package:solevault/main.dart';
import 'package:solevault/theme/appearance_cubit.dart';

class Memory implements Vault {
  final records = <String, String>{};
  @override
  Future<Data?> read(String key) async => jsonDecode(records[key] ?? 'null');
  @override
  Future<void> write(String key, Data? value) async {
    records[key] = jsonEncode(value);
  }
}

class Prefs implements SharedPreferencesAsync {
  final values = <String, dynamic>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String v) async {
    values[key] = v;
  }

  @override
  Future<bool?> getBool(String key) async => values[key];
  @override
  Future<void> setBool(String key, bool v) async {
    values[key] = v;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final raw = File('assets/catalog.json').readAsStringSync();
  final catalog = LocalCatalog(latency: Duration.zero, loader: () async => raw);
  const user = Account(
    id: 'one',
    displayName: 'Test',
    method: LoginMethod.guest,
  );
  test('Protected URLs require a session', () {
    for (final path in [
      '/',
      '/shoe/sv094',
      '/bag',
      '/profile',
      '/checkout',
      '/orders',
      '/settings',
    ]) {
      expect(guard(Gate.login, path), '/login');
      expect(guard(Gate.member, path), isNull);
    }
    expect(guard(Gate.member, '/login'), '/');
  });
  test('Local signup, logout, challenge and password rotation', () async {
    final mem = Memory();
    final a = LocalAuth(
      mem,
      derive: (password, salt) async =>
          base64Encode(utf8.encode(salt + password)),
    );
    const email = 'a@example.test';
    final s = await a.register('Alex', email, 'password1');
    expect((await a.restore())!.account.id, s.account.id);
    await a.logout();
    expect(await a.restore(), isNull);
    await expectLater(
      a.login(email, 'Incorrect1'),
      throwsA(AuthIssue.credentials),
    );
    final pin = await a.challenge(email);
    await expectLater(
      a.reset(email, '000000', 'NewPass11'),
      throwsA(AuthIssue.expired),
    );
    await a.reset(email, pin, 'NewPass11');
    await expectLater(
      a.reset(email, pin, 'NewPass22'),
      throwsA(AuthIssue.expired),
    );
    expect((await a.login(email, 'NewPass11')).account.id, s.account.id);
  });
  test('Luhn, networks, expiry', () {
    expect(validCard('4242 4242 4242 4242'), isTrue);
    expect(validCard('4242 4242 4242 4243'), isFalse);
    expect(validCard('5555 5555 5555 4444'), isTrue);
    expect(networkOf('2221'), Network.mastercard);
    expect(networkOf('2721'), isNull);
    expect(validExpiry('12/29', DateTime(2030)), isFalse);
    expect(validExpiry('01/30', DateTime(2030)), isTrue);
  });
  test('Isolated bags, persisted order and verified reviews', () async {
    final vault = Memory();
    final repo = LocalShop(vault);
    final shop = ShopCubit(repo, catalog);
    addTearDown(shop.close);
    await shop.connect(user);
    final p = shop.state.products.first, v = p.variants.first;
    final n = v.stock.keys.firstWhere(v.available);
    expect(shop.review(p, 5, 'Great pair', null), isFalse);
    shop.add(BagItem(shoe: p, variantId: v.id, size: n));
    shop.coupon('WELCOME20');
    shop.toggle('likes', p.id);
    await shop.connect(
      const Account(id: 'two', displayName: 'T', method: LoginMethod.apple),
    );
    expect(shop.state.lines, isEmpty);
    expect(shop.state.likes, isEmpty);
    await shop.connect(user);
    final sum = shop.state.net;
    expect(sum, 51920);
    final order = await shop.complete(
      address: {'name': 'User'},
      delivery: Delivery.pickup,
      method: PaymentMethod.cash,
      authorized: sum,
    );
    expect(order, isNotNull);
    expect(shop.state.count, 0);
    expect(shop.review(p, 5, 'Great pair', null), isTrue);
    expect(shop.review(p, 5, 'Great pair', null), isFalse);
    await shop.connect(user);
    expect(shop.state.orders.single['total'], sum);
    expect(shop.state.reviews.length, 1);
    expect(vault.records.keys, contains('shop.one'));
    expect(vault.records['shop.one'], isNot(contains('cvv')));
  });
  for (final size in const [Size(320, 568), Size(390, 860), Size(800, 1280)]) {
    testWidgets('App journey $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      GoogleFonts.config.allowRuntimeFetching = false;
      final mem = Memory(),
          prefs = Prefs(),
          shop = ShopCubit(LocalShop(mem), catalog);
      final gate = GateCubit(LocalAuth(mem), prefs, shop);
      final appearance = await AppearanceCubit.restore(prefs);
      final items = const CatalogCodec().decode(raw);
      await t.runAsync(() async {
        for (final f in {
          'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
          'VaultFallback': 'assets/fonts/NotoSans-Fallback.ttf',
        }.entries) {
          final loader = FontLoader(f.key)..addFont(rootBundle.load(f.value));
          await loader.load();
        }
        final file = File('assets/intro/one.jpg');
        final image = (await (await ui.instantiateImageCodec(
          file.readAsBytesSync(),
          targetWidth: 100,
        )).getNextFrame()).image;
        for (final p in items) {
          for (final u in p.variants.expand((v) => v.photos)) {
            PaintingBinding.instance.imageCache.putIfAbsent(
              CachedNetworkImageProvider(u.toString()),
              () => OneFrameImageStreamCompleter(
                Future.value(ImageInfo(image: image.clone())),
              ),
            );
          }
        }
      });
      await t.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: gate),
            BlocProvider.value(value: shop),
            BlocProvider.value(value: appearance),
          ],
          child: const SoleVault(),
        ),
      );
      Future<void> wait([int n = 4]) async {
        for (int i = 0; i < n; i++) {
          await t.pump(const Duration(milliseconds: 200));
        }
      }

      await wait();
      final router = GoRouter.of(t.element(find.byType(Navigator).first));
      router.go('narxoz://store/product/sv094');
      await wait();
      gate.move(Gate.intro);
      await wait();
      expect(find.text('Пропустить'), findsOneWidget);
      await t.tap(find.text('Пропустить'));
      await wait();
      expect(find.text('Войти как гость'), findsOneWidget);
      await t.ensureVisible(find.text('Войти как гость'));
      await t.tap(find.text('Войти как гость'));
      await wait(11);
      expect(gate.state, Gate.member);
      expect(find.text('360°'), findsOneWidget);
      router.go('/');
      await wait();
      final r = GoRouter.of(t.element(find.byType(NavigationBar)));
      void check() => expect(t.takeException(), isNull);
      check();
      for (final path in [
        '/catalog',
        '/favorites',
        '/profile',
        '/settings',
        '/daily',
        '/match',
        '/compare',
        '/shoe/sv094',
      ]) {
        r.go(path);
        await wait();
        check();
      }
      await t.tap(find.text('360°'));
      await wait();
      check();
      final p = shop.state.products.first, v = p.variants.first;
      shop.add(
        BagItem(
          shoe: p,
          variantId: v.id,
          size: v.stock.keys.firstWhere(v.available),
        ),
      );
      shop.remember('addresses', {
        'id': 'addr',
        'city': 'Almaty',
        'street': 'Abay 10',
        'name': 'Alex',
        'phone': '77000000000',
      });
      r.go('/bag');
      await wait();
      check();
      r.push('/checkout');
      await wait();
      check();
      for (int i = 0; i < 2; i++) {
        await t.tap(find.text('Продолжить'));
        await wait();
      }
      await t.tap(find.text('Наличные'));
      await wait();
      await t.tap(find.text('Продолжить'));
      await wait();
      await t.tap(find.textContaining('Подтвердить ·'));
      await wait(14);
      expect(shop.state.orders.length, 1);
      check();
      r.go('/profile');
      await wait();
      await gate.logout();
      await wait();
      expect(find.text('Войти как гость'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await gate.close();
      await shop.close();
      await appearance.close();
    });
  }
}
