import '../../../core/presentation/ui.dart';
import '../../catalog/presentation/cards.dart';
import '../../checkout/domain/order.dart';
import '../domain/bag.dart';

class BagPage extends StatelessWidget {
  const BagPage({super.key});
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final left = Delivery.freeAt - s.net;
    return Screen(
      '${t("Корзина", "Себет", "Bag")} · ${s.count}',
      s.lines.isEmpty
          ? Empty(
              t('Пока пусто', 'Себет бос', 'Your bag is empty'),
              caption: t(
                'Сохранённые пары ждут в избранном',
                'Таңдаулыларды қараңыз',
                'Explore your saved pairs',
              ),
              tap: () => c.go('/catalog'),
            )
          : ListView(
              padding: pad,
              children: [
                Glass(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        left > 0
                            ? '${t("До бесплатной доставки", "Тегін жеткізуге дейін", "Free courier in")} ${c.money(left)}'
                            : t(
                                'Курьер бесплатно',
                                'Курьер тегін',
                                'Free courier unlocked',
                              ),
                        style: c.type.titleMedium,
                      ),
                      sm,
                      TweenAnimationBuilder<double>(
                        tween: Tween(
                          begin: 0,
                          end: (s.net / Delivery.freeAt).clamp(0.0, 1.0),
                        ),
                        duration: 500.ms,
                        builder: (_, v, child) => LinearProgressIndicator(
                          value: v,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                    ],
                  ),
                ),
                gap,
                for (final l in s.lines) BagTile(l, key: ValueKey(l.id)),
                const Coupon(),
                gap,
                Summary(s, Delivery.courier),
                Shelf(
                  t('Вам может понравиться', 'Ұнауы мүмкін', 'You might like'),
                  'bag',
                  s.products.where(
                    (e) => !s.lines.any((l) => l.shoe.id == e.id),
                  ),
                ),
              ],
            ),
      back: Navigator.of(c).canPop(),
      bottom: s.lines.isEmpty
          ? null
          : ActionButton(
              '${t('Оформить', 'Рәсімдеу', 'Checkout')} · ${c.money(s.net + Delivery.courier.cost(s.net))}',
              () => c.push('/checkout'),
            ),
    );
  }
}

class BagTile extends StatelessWidget {
  final BagItem l;
  const BagTile(this.l, {super.key});
  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    void remove() {
      final store = c.shop, code = c.s.promo, uid = c.s.user.id;
      store.edit(l, qty: 0);
      c.say(
        t('Удалено из корзины', 'Себеттен алынды', 'Removed'),
        undo: () {
          if (store.state.user.id == uid &&
              store.add(l) &&
              store.state.promo.isEmpty &&
              code.isNotEmpty) {
            store.coupon(code);
          }
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey(l.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => remove(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: pad,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            color: Colors.redAccent,
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        child: Glass(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => details(c, l.shoe, variant: l.variantId),
                child: SizedBox(
                  width: 84,
                  height: 104,
                  child: Picture(l.color.photos.first.toString()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.shoe.title, style: c.type.titleMedium),
                    Text(l.color.name, style: c.type.bodySmall),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        DropdownButton<int>(
                          value: l.size,
                          items: [
                            for (final e in l.color.stock.entries)
                              DropdownMenuItem(
                                value: e.key,
                                enabled: e.value >= l.quantity,
                                child: Text('EU ${e.key}'),
                              ),
                          ],
                          onChanged: (n) {
                            if (!c.shop.edit(l, size: n)) {
                              c.say(
                                t(
                                  'Недостаточно товара',
                                  'Саны жеткіліксіз',
                                  'Not enough stock',
                                ),
                              );
                            }
                          },
                        ),
                        Text(c.money(l.amount), style: c.type.labelLarge),
                      ],
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        IconButton(
                          onPressed: l.quantity == 1
                              ? remove
                              : () => c.shop.edit(l, qty: l.quantity - 1),
                          icon: Icon(
                            l.quantity == 1
                                ? Icons.delete_outline
                                : Icons.remove,
                          ),
                        ),
                        AnimatedSwitcher(
                          duration: 220.ms,
                          child: Text(
                            '${l.quantity}',
                            key: ValueKey(l.quantity),
                            style: c.type.titleMedium,
                          ),
                        ),
                        IconButton(
                          onPressed: l.quantity == l.color.stock[l.size]
                              ? null
                              : () => c.shop.edit(l, qty: l.quantity + 1),
                          icon: const Icon(Icons.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ).animate().fadeIn().slideY(begin: .04, end: 0),
    );
  }
}

class Coupon extends StatefulWidget {
  const Coupon({super.key});
  @override
  State<Coupon> createState() => _CouponState();
}

class _CouponState extends State<Coupon> {
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    void apply() {
      if (!c.shop.coupon(text.text)) {
        c.say(t('Проверьте код', 'Кодты тексеріңіз', 'Invalid code'));
      }
    }

    return AnimatedSwitcher(
      duration: 300.ms,
      child: s.percent > 0
          ? Glass(
              key: ValueKey(s.promo),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.verified, color: c.palette.accent),
                title: Text('${s.promo}   −${s.percent}%'),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => c.shop.patch({'promo': ''}),
                ),
              ),
            ).animate().scaleXY(begin: .93)
          : TextField(
              controller: text,
              onSubmitted: (_) => apply(),
              decoration: InputDecoration(
                labelText: t('Промокод', 'Промокод', 'Promo code'),
                helperText: 'SOLE10  ·  WELCOME20',
                suffixIcon: IconButton(
                  onPressed: apply,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
    );
  }
}

class Summary extends StatelessWidget {
  final ShopState state;
  final Delivery delivery;
  const Summary(this.state, this.delivery, {super.key});
  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    final fee = delivery.cost(state.net);
    Widget line(String label, int amount) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(c.money(amount)),
        ],
      ),
    );
    return Glass(
      child: Column(
        children: [
          line(t('Товары', 'Тауарлар', 'Items'), state.subtotal),
          if (state.discount > 0)
            line(t('Скидка', 'Жеңілдік', 'Discount'), -state.discount),
          line(t('Доставка', 'Жеткізу', 'Shipping'), fee),
          const Divider(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  t('Итого', 'Барлығы', 'Total'),
                  style: c.type.titleMedium,
                ),
              ),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: 0, end: state.net + fee),
                duration: 420.ms,
                builder: (c, v, _) =>
                    Text(c.money(v), style: c.type.titleLarge),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
