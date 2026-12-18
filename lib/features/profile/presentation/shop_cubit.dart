import 'dart:async';
import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/data/vault.dart';
import '../../auth/domain/account.dart';
import '../../cart/domain/bag.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/data/product.dart';
import '../../checkout/domain/order.dart';
import '../../product/domain/sneaker.dart';
import '../../profile/domain/profile.dart';
import '../data/shop_repository.dart';

List<Data> rows(Data m, String key) => (m[key] as List? ?? []).cast<Data>();
String dayKey(DateTime now) => now.toLocal().toIso8601String().substring(0, 10);

class ShopState {
  final Account user;
  final List<Sneaker> products;
  final Data data;
  final bool failed;
  const ShopState(this.user, this.products, this.data, {this.failed = false});
  Sneaker shoe(String id) => products.firstWhere((p) => p.id == id);
  List<String> ids(String key) => List<String>.from(data[key] ?? []);
  List<Data> get orders => rows(data, 'orders');
  List<Data> get addresses => rows(data, 'addresses');
  List<Data> get cards => rows(data, 'cards');
  List<Data> get reviews => rows(data, 'reviews');
  List<Data> get notices => rows(data, 'notices');
  List<String> get likes => ids('likes');
  List<String> get compare => ids('compare');
  String get name => data['name'] ?? user.displayName;
  String get language => data['language'] ?? 'ru';
  String get currency => data['currency'] ?? 'KZT';
  bool get alerts => data['alerts'] ?? true;
  int get spend => orders.fold(0, (a, e) => a + (e['total'] as int));
  Loyalty get loyalty => Loyalty(points: spend ~/ 100, lifetimeSpend: spend);
  String get favoriteBrand {
    final totals = <String, int>{};
    for (final o in orders) {
      for (final l in rows(o, 'items')) {
        final String b = l['brand'];
        totals[b] = (totals[b] ?? 0) + (l['qty'] as int);
      }
    }
    return totals.isEmpty
        ? '—'
        : totals.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  bool purchased(String id) =>
      orders.any((o) => rows(o, 'items').any((l) => l['product'] == id));
  bool reviewed(String id) => reviews.any((r) => r['product'] == id);
  BagItem line(Data e) => BagItem(
    shoe: shoe(e['product']),
    variantId: e['variant'],
    size: e['size'],
    quantity: e['qty'],
  );
  List<BagItem> get lines => rows(data, 'bag').map(line).toList();
  int get count => lines.fold(0, (a, e) => a + e.quantity);
  int get subtotal => lines.fold(0, (a, e) => a + e.amount);
  int get prize =>
      data['rewardDay'] == dayKey(DateTime.now()) &&
          !(data['rewardUsed'] ?? false)
      ? data['prize'] ?? 0
      : 0;
  String get promo => data['promo'] ?? '';
  int get percent =>
      promo == 'DAILY' ? prize : Promo.parse(promo)?.percent ?? 0;
  int get discount => (subtotal * percent / 100).round();
  int get net => subtotal - discount;
  DateTime get release =>
      DateTime.fromMillisecondsSinceEpoch(data['release'] ?? 0);
  Sneaker get daily =>
      products[DateTime.now().difference(DateTime(2020)).inDays %
          products.length];
}

Data serialize(BagItem l) => {
  'product': l.shoe.id,
  'brand': l.shoe.brand,
  'model': l.shoe.model,
  'variant': l.variantId,
  'size': l.size,
  'qty': l.quantity,
  'color': l.color.name,
  'price': l.shoe.price,
  'image': l.color.photos.first.toString(),
};
const vacant = ShopState(
  Account(id: '', displayName: '', method: LoginMethod.guest),
  [],
  {},
);

class ShopCubit extends Cubit<ShopState> {
  final ShopRepository store;
  final CatalogRepository catalog;
  Future<void> _pending = Future.value();
  Timer? timer;
  bool submitting = false;
  ShopCubit(this.store, this.catalog) : super(vacant);
  Future<void> connect(Account account) async {
    await _pending;
    final first = await catalog.fetch(limit: 100);
    final list = first.items.toList();
    var next = first.nextOffset;
    while (next != null) {
      final page = await catalog.fetch(offset: next, limit: 100);
      list.addAll(page.items);
      next = page.nextOffset;
    }
    if (list.isEmpty) throw StateError('Empty catalog');
    final data = await store.load(account.id);
    for (final row in rows(data, 'cloud')) {
      list.add(Product.fromJson(row).toSneaker());
    }
    final fresh = data['release'] == null;
    data['release'] ??= DateTime.now()
        .add(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    final ready = ShopState(account, List.unmodifiable(list), data);
    ready.lines;
    if (fresh) await store.save(account.id, data);
    emit(ready);
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
    tick();
  }

  // Retain old SKUs so a saved bag still resolves after a feed change.
  Future<bool> mergeCloud(List<Product> feed) {
    final merged = <int, Product>{for (final p in feed) p.id: p};
    for (final row in rows(state.data, 'cloud')) {
      final p = Product.fromJson(row);
      merged.putIfAbsent(p.id, () => p);
    }
    final items = List<Sneaker>.unmodifiable([
      ...state.products.where((p) => !p.id.startsWith('dj')),
      ...merged.values.map((p) => p.toSneaker()),
    ]);
    return patch({
      'cloud': merged.values.map((p) => p.toJson()).toList(),
    }, products: items);
  }

  void tick() {
    if (state == vacant) return;
    final now = DateTime.now();
    if (state.data['dropSent'] != true && !now.isBefore(state.release)) {
      final msg = {
        'kind': 'drop',
        'at': now.toIso8601String(),
        'product': state.products.firstWhere((s) => s.tag == Label.limited).id,
      };
      patch({
        'dropSent': true,
        if (state.alerts) 'notices': [msg, ...state.notices],
      });
    }
    if (state.promo == 'DAILY' && state.prize == 0) patch({'promo': ''});
  }

  void disconnect() {
    timer?.cancel();
    emit(vacant);
  }

  @override
  Future<void> close() {
    timer?.cancel();
    return super.close();
  }

  Future<bool> patch(Data changes, {List<Sneaker>? products}) {
    final old = state;
    if (old == vacant) return Future.value(false);
    final updated = ShopState(old.user, products ?? old.products, {
      ...old.data,
      ...changes,
    });
    emit(updated);
    final result = _pending.then(
      (_) => store.save(updated.user.id, updated.data),
    );
    _pending = result.catchError((Object e) {
      if (!isClosed && identical(updated, state)) {
        emit(
          ShopState(updated.user, updated.products, updated.data, failed: true),
        );
      }
    });
    return result.then((_) => true, onError: (_) => false);
  }

  void toggle(String key, String id) {
    final ids = state.ids(key);
    if (!ids.remove(id)) {
      if (key == 'compare' && ids.length == 2) ids.removeAt(0);
      ids.add(id);
    }
    patch({key: ids});
  }

  bool add(BagItem item) {
    final lines = state.lines;
    final i = lines.indexWhere((l) => l.id == item.id);
    if (i < 0) {
      lines.add(item);
    } else {
      final n = lines[i].quantity + item.quantity;
      if (n > (item.color.stock[item.size] ?? 0)) return false;
      lines[i] = item.change(quantity: n);
    }
    patch({'bag': lines.map(serialize).toList()});
    return true;
  }

  bool edit(BagItem item, {int? qty, int? size}) {
    final lines = state.lines;
    final index = lines.indexWhere((l) => l.id == item.id);
    if (index < 0) return false;
    lines.removeAt(index);
    if (qty != 0) {
      try {
        var next = item.change(quantity: qty, size: size);
        final other = lines.indexWhere((l) => l.id == next.id);
        if (other != -1) {
          next = next.change(
            quantity: next.quantity + lines.removeAt(other).quantity,
          );
        }
        lines.insert(min(index, lines.length), next);
      } on ArgumentError {
        return false;
      }
    }
    patch({
      'bag': lines.map(serialize).toList(),
      if (lines.isEmpty) 'promo': '',
    });
    return true;
  }

  bool coupon(String value) {
    final code = value.trim().toUpperCase();
    if (Promo.parse(code) == null && !(code == 'DAILY' && state.prize > 0)) {
      return false;
    }
    patch({'promo': code});
    return true;
  }

  void remember(String key, Data value) {
    patch({
      key: [
        value,
        ...rows(state.data, key).where((e) => e['id'] != value['id']),
      ],
    });
  }

  Future<String?> complete({
    required Data address,
    required Delivery delivery,
    required PaymentMethod method,
    required int authorized,
  }) async {
    if (submitting || state.lines.isEmpty) return null;
    submitting = true;
    try {
      final s = state;
      final total = s.net + delivery.cost(s.net);
      if (total != authorized) return null;
      final now = DateTime.now();
      final id = 'SV-${now.millisecondsSinceEpoch}';
      final order = {
        'id': id,
        'at': now.toIso8601String(),
        'items': s.lines.map(serialize).toList(),
        'address': address,
        'delivery': delivery.name,
        'method': method.name,
        'total': total,
        'shipping': delivery.cost(s.net),
        'discount': s.discount,
        'promo': s.promo,
      };
      final changes = {
        'orders': [order, ...s.orders],
        'notices': [
          {'kind': 'order', 'id': id, 'at': order['at']},
          ...s.notices,
        ],
        'bag': [],
        'promo': '',
        if (s.promo == 'DAILY') 'rewardUsed': true,
      };
      final saved = await patch(changes);
      if (!saved) {
        await patch({
          'orders': s.orders,
          'notices': s.notices,
          'bag': s.lines.map(serialize).toList(),
          'promo': s.promo,
          'rewardUsed': s.data['rewardUsed'] ?? false,
        });
        return null;
      }
      return id;
    } finally {
      submitting = false;
    }
  }

  bool review(Sneaker product, int stars, String body, String? photo) {
    if (!state.purchased(product.id) ||
        state.reviewed(product.id) ||
        body.trim().length < 5 ||
        stars < 1 ||
        stars > 5) {
      return false;
    }
    remember('reviews', {
      'id': nonce(),
      'product': product.id,
      'name': state.name,
      'text': body.trim(),
      'stars': stars,
      'photo': photo,
      'at': DateTime.now().toIso8601String(),
    });
    return true;
  }
}
