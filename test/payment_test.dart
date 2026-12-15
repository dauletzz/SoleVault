import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:solevault/core/presentation/ui.dart';
import 'package:solevault/features/auth/domain/account.dart';
import 'package:solevault/features/catalog/data/local_catalog.dart';
import 'package:solevault/features/cart/domain/bag.dart';
import 'package:solevault/features/checkout/domain/order.dart';
import 'package:solevault/features/checkout/data/payment.dart';
import 'package:solevault/features/checkout/presentation/checkout.dart';
import 'package:solevault/features/profile/data/shop_repository.dart';
import 'package:google_fonts/google_fonts.dart';
import 'flow_test.dart' show Memory;

class DeclineOnce implements Gateway {
  int calls = 0;
  @override
  Future<bool> authorize(PaymentMethod method, int amount) async {
    expect(method, PaymentMethod.card);
    expect(amount, 66890);
    return ++calls > 1;
  }
}

void main() {
  testWidgets('Card: 3DS, decline, retry, single commit and no saved PAN', (
    t,
  ) async {
    t.view.physicalSize = const Size(430, 920);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    GoogleFonts.config.allowRuntimeFetching = false;
    final mem = Memory(), gateway = DeclineOnce();
    final shop = ShopCubit(
      LocalShop(mem),
      LocalCatalog(
        loader: () async => File('assets/catalog.json').readAsStringSync(),
        latency: Duration.zero,
      ),
    );
    await t.runAsync(() async {
      await shop.connect(
        const Account(
          id: 'test',
          displayName: 'Test',
          method: LoginMethod.guest,
        ),
      );
    });
    final p = shop.state.products.first, v = p.variants.first;
    shop.add(
      BagItem(
        shoe: p,
        variantId: v.id,
        size: v.stock.keys.firstWhere(v.available),
      ),
    );
    shop.remember('addresses', {
      'id': 'a',
      'city': 'Test',
      'name': 'Test',
      'street': 'Demo 1',
      'phone': '7000000000',
    });
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, s) => Checkout(gateway: gateway),
        ),
        GoRoute(path: '/success/:id', builder: (_, s) => const Text('done')),
      ],
    );
    await t.pumpWidget(
      BlocProvider.value(
        value: shop,
        child: MaterialApp.router(
          routerConfig: router,
          theme: VaultTheme.build(Brightness.dark),
        ),
      ),
    );
    Future<void> wait() async {
      for (int i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 180));
      }
    }

    Future<void> tap(String label) async {
      final f = find.textContaining(label);
      await t.ensureVisible(f);
      await t.tap(f);
      await wait();
    }

    await wait();
    await tap('Продолжить');
    await tap('Продолжить');
    await tap('Подставить тестовую Visa');
    await tap('Сохранить маску карты');
    await tap('Продолжить');
    for (int i = 0; i < 2; i++) {
      await tap(i == 0 ? 'Подтвердить ·' : 'Повторить ·');
      expect(find.text('3D Secure'), findsOneWidget);
      final code = t.widget<SelectableText>(find.byType(SelectableText)).data!;
      await t.enterText(find.byType(TextField).last, code);
      await wait();
      await tap('OK');
      if (i == 0) {
        expect(shop.state.orders, isEmpty);
        expect(shop.state.lines, hasLength(1));
      }
    }
    expect(find.text('done'), findsOneWidget);
    expect(gateway.calls, 2);
    expect(shop.state.orders, hasLength(1));
    expect(shop.state.cards.single['last'], '4242');
    expect(mem.records.values.join(), isNot(contains('4242424242424242')));
    expect(mem.records.values.join(), isNot(contains('4242 4242 4242 4242')));
    expect(mem.records.values.join(), isNot(contains('cvv')));
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await shop.close();
  });
}
