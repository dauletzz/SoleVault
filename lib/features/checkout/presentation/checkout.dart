import 'dart:math';
import 'package:confetti/confetti.dart';
import '../../../core/presentation/ui.dart';
import '../../cart/presentation/bag_page.dart';
import '../data/payment.dart';
import '../domain/order.dart';
import 'payment_form.dart';

String deliveryName(BuildContext c, Delivery d) => [
  c.tr('Курьер', 'Курьер', 'Courier'),
  c.tr('Самовывоз', 'Алып кету', 'Pickup'),
  c.tr('Экспресс', 'Экспресс', 'Express'),
][d.index];
String paymentName(BuildContext c, PaymentMethod p) => [
  c.tr('Карта', 'Карта', 'Card'),
  'Kaspi',
  'Apple Pay',
  c.tr('Наличные', 'Қолма-қол', 'Cash'),
][p.index];
String addressText(Data a) =>
    [a['name'], a['city'], a['street'], a['phone']].join(' · ');
Future<Data?> editAddress(BuildContext c, [Data? initial]) async {
  final key = GlobalKey<FormState>();
  final data = <String, dynamic>{'id': nonce(), 'name': c.s.name, ...?initial};
  return showModalBottomSheet<Data>(
    context: c,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (m) {
      final t = m.tr;
      return SingleChildScrollView(
        padding: pad.add(
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(m).bottom),
        ),
        child: Form(
          key: key,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('Адрес доставки', 'Мекенжай', 'Delivery address'),
                style: m.type.titleLarge,
              ),
              gap,
              for (final e in {
                'name': t('Получатель', 'Алушы', 'Recipient'),
                'phone': t('Телефон', 'Телефон', 'Phone'),
                'city': t('Город', 'Қала', 'City'),
                'street': t(
                  'Улица, дом, квартира',
                  'Көше, үй, пәтер',
                  'Street, house, unit',
                ),
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    initialValue: data[e.key],
                    decoration: InputDecoration(labelText: e.value),
                    textInputAction: TextInputAction.next,
                    keyboardType: e.key == 'phone'
                        ? TextInputType.phone
                        : TextInputType.streetAddress,
                    onChanged: (v) => data[e.key] = v.trim(),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (e.key == 'phone')
                        return RegExp(
                              r'^\+?\d{10,15}$',
                            ).hasMatch(value.replaceAll(RegExp(r'[\s()-]'), ''))
                            ? null
                            : '+7 700 000 00 00';
                      return value.length >= (e.key == 'street' ? 5 : 2)
                          ? null
                          : t('Заполните поле', 'Толтырыңыз', 'Required');
                    },
                  ),
                ),
              ActionButton(t('Сохранить', 'Сақтау', 'Save'), () {
                if (key.currentState!.validate()) {
                  c.shop.remember('addresses', data);
                  Navigator.pop(m, data);
                }
              }),
            ],
          ),
        ),
      );
    },
  );
}

class Checkout extends StatefulWidget {
  final Gateway? gateway;
  const Checkout({this.gateway, super.key});
  @override
  State<Checkout> createState() => _CheckoutState();
}

class _CheckoutState extends State<Checkout> {
  final form = GlobalKey<FormState>();
  late final gateway = widget.gateway ?? Sandbox();
  int step = 0;
  late Data? address = context.s.addresses.firstOrNull;
  Delivery delivery = Delivery.courier;
  PaymentMethod method = PaymentMethod.card;
  Data? stored;
  Data mask = {};
  bool busy = false, failed = false;
  Future<bool> verify() async {
    final pin = '${100000 + Random.secure().nextInt(900000)}';
    String entered = '';
    final t = context.tr;
    final deadline = DateTime.now().add(const Duration(minutes: 3));
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (d) => StatefulBuilder(
            builder: (d, update) => AlertDialog(
              scrollable: true,
              title: const Text('3D Secure'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    t(
                      'Демо SMS · 3 минуты',
                      'Сынақ SMS · 3 минут',
                      'Simulated SMS · 3 minutes',
                    ),
                  ),
                  gap,
                  SelectableText(pin, style: d.type.headlineMedium),
                  TextField(
                    autofocus: true,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    onChanged: (v) => update(() => entered = v),
                    decoration: InputDecoration(
                      labelText: 'SMS',
                      errorText: entered.length == 6 && entered != pin
                          ? t('Неверный код', 'Код қате', 'Wrong code')
                          : null,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d, false),
                  child: Text(t('Отмена', 'Бас тарту', 'Cancel')),
                ),
                FilledButton(
                  onPressed: entered == pin
                      ? () =>
                            Navigator.pop(d, DateTime.now().isBefore(deadline))
                      : null,
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        ) ??
        false;
  }

  Future<void> next() async {
    if (busy) return;
    final c = context, t = c.tr;
    if (step == 0 && address == null) {
      c.say(t('Укажите адрес', 'Мекенжайды енгізіңіз', 'Add an address'));
      return;
    }
    if (step == 2 &&
        method == PaymentMethod.card &&
        stored == null &&
        !(form.currentState?.validate() ?? false))
      return;
    if (step < 3) {
      FocusScope.of(c).unfocus();
      setState(() => step++);
      return;
    }
    final total = c.s.net + delivery.cost(c.s.net);
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (method == PaymentMethod.card && !await verify()) return;
      if (!mounted) return;
      if (!await gateway.authorize(method, total)) {
        if (mounted) setState(() => failed = true);
        return;
      }
      if (!mounted) return;
      final id = await c.shop.complete(
        address: address!,
        delivery: delivery,
        method: method,
        authorized: total,
      );
      if (!mounted) return;
      if (id == null) {
        setState(() => failed = true);
        return;
      }
      if (method == PaymentMethod.card &&
          stored == null &&
          mask['save'] == true) {
        c.shop.remember('cards', {
          'id': '${mask["type"]}${mask["last"]}',
          'last': mask['last'],
          'type': mask['type'],
        });
      }
      c.go('/success/$id');
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final labels = [
      t('Адрес', 'Мекенжай', 'Address'),
      t('Доставка', 'Жеткізу', 'Shipping'),
      t('Оплата', 'Төлем', 'Payment'),
      t('Проверка', 'Тексеру', 'Review'),
    ];
    final fee = delivery.cost(s.net);
    return PopScope(
      canPop: !busy && step == 0,
      onPopInvokedWithResult: (ok, _) {
        if (!ok && !busy && step > 0)
          setState(() {
            step--;
            failed = false;
          });
      },
      child: Screen(
        t('Оформление', 'Тапсырыс', 'Checkout'),
        ListView(
          padding: pad,
          children: [
            Row(
              children: [
                for (int i = 0; i < 4; i++)
                  Expanded(
                    child: InkWell(
                      onTap: i < step && !busy
                          ? () => setState(() {
                              step = i;
                              failed = false;
                            })
                          : null,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: i <= step
                                ? c.palette.accent
                                : c.palette.panel,
                            foregroundColor: i <= step
                                ? c.palette.onAccent
                                : c.palette.ink,
                            child: i < step
                                ? const Icon(Icons.check, size: 18)
                                : Text('${i + 1}'),
                          ),
                          sm,
                          FittedBox(
                            child: Text(labels[i], style: c.type.labelLarge),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            gap,
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: (step + 1) / 4),
              duration: VaultTheme.motion,
              builder: (_, v, child) => LinearProgressIndicator(value: v),
            ),
            gap,
            Text(
              t(
                'Демо-заказ. Не вводите реальные данные.',
                'Сынақ тапсырысы. Нақты деректерді енгізбеңіз.',
                'Simulation. Use fictitious details.',
              ),
              style: c.type.bodySmall,
            ),
            gap,
            if (busy) ...[
              const Skeleton(height: 150),
              gap,
              Text(
                    t('Обработка…', 'Өңделуде…', 'Processing…'),
                    style: c.type.headlineMedium,
                  )
                  .animate(onPlay: (a) => a.repeat(reverse: true))
                  .fade(begin: .45, end: 1),
            ] else
              Column(
                key: ValueKey(step),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (step == 0) ...[
                    for (final a in s.addresses)
                      RadioListTile<String>(
                        value: a['id'],
                        groupValue: address?['id'],
                        onChanged: (_) => setState(() => address = a),
                        title: Text(a['city']),
                        subtitle: Text(addressText(a)),
                      ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_location_alt_outlined),
                      onPressed: () async {
                        final a = await editAddress(c);
                        if (mounted && a != null) setState(() => address = a);
                      },
                      label: Text(
                        t('Добавить адрес', 'Мекенжай қосу', 'Add address'),
                      ),
                    ),
                  ],
                  if (step == 1)
                    for (final d in Delivery.values)
                      RadioListTile<Delivery>(
                        value: d,
                        groupValue: delivery,
                        onChanged: (v) => setState(() => delivery = v!),
                        title: Text(
                          '${deliveryName(c, d)} · ${c.money(d.cost(s.net))}',
                        ),
                        subtitle: Text(
                          d == Delivery.pickup
                              ? '${address?["city"]} · SoleVault Central · 1–3 ${t("дня", "күн", "days")}'
                              : '${d.minDays}–${d.maxDays} ${t("дня", "күн", "days")}',
                        ),
                      ),
                  if (step == 2) ...[
                    for (final p in PaymentMethod.values)
                      RadioListTile<PaymentMethod>(
                        value: p,
                        groupValue: method,
                        title: Text(paymentName(c, p)),
                        secondary: Icon(
                          [
                            Icons.credit_card,
                            Icons.qr_code,
                            Icons.apple,
                            Icons.payments_outlined,
                          ][p.index],
                        ),
                        onChanged: (v) => setState(() => method = v!),
                      ),
                    if (method == PaymentMethod.card) ...[
                      if (s.cards.isNotEmpty)
                        DropdownButton<String>(
                          isExpanded: true,
                          value: stored?['id'] ?? '',
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(
                                t('Другая карта', 'Басқа карта', 'New card'),
                              ),
                            ),
                            for (final card in s.cards)
                              DropdownMenuItem(
                                value: card['id'],
                                child: Text(
                                  '${card["type"]} •••• ${card["last"]}',
                                ),
                              ),
                          ],
                          onChanged: (id) => setState(
                            () => stored = s.cards
                                .where((e) => e['id'] == id)
                                .firstOrNull,
                          ),
                        ),
                      if (stored == null)
                        Form(
                          key: form,
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          child: PaymentForm((m) => mask = m),
                        ),
                    ] else
                      Glass(
                        child: Text(
                          method == PaymentMethod.cash
                              ? t(
                                  'При получении',
                                  'Алу кезінде',
                                  'Pay on delivery',
                                )
                              : t(
                                  'Демо без списания денег',
                                  'Ақша алынбайды',
                                  'Simulated payment',
                                ),
                        ),
                      ),
                  ],
                  if (step == 3) ...[
                    Glass(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            addressText(address!),
                            style: c.type.titleMedium,
                          ),
                          sm,
                          Text(
                            deliveryName(c, delivery) +
                                (delivery == Delivery.pickup
                                    ? ' · SoleVault Central'
                                    : ''),
                          ),
                          sm,
                          Text(
                            paymentName(c, method) +
                                (method == PaymentMethod.card
                                    ? ' •••• ${(stored ?? mask)["last"]}'
                                    : ''),
                          ),
                          const Divider(),
                          for (final l in s.lines)
                            Text(
                              '${l.shoe.title} · ${l.color.name} · EU ${l.size} × ${l.quantity} · ${c.money(l.amount)}',
                            ),
                        ],
                      ),
                    ),
                    gap,
                    if (failed)
                      Text(
                        t(
                          'Не удалось подтвердить заказ. Корзина сохранена. Повторите попытку.',
                          'Қате. Себет сақталды. Қайта көріңіз.',
                          'Not confirmed. Your bag is intact. Retry.',
                        ),
                        style: TextStyle(color: Theme.of(c).colorScheme.error),
                      ).animate().shake(),
                  ],
                ],
              ).animate().fadeIn().slideX(begin: .07, end: 0),
            gap,
            if (s.lines.isNotEmpty) Summary(s, delivery),
          ],
        ),
        bottom: busy
            ? null
            : ActionButton(
                step < 3
                    ? t('Продолжить', 'Жалғастыру', 'Next')
                    : '${failed ? t("Повторить", "Қайталау", "Retry") : t("Подтвердить", "Растау", "Confirm")} · ${c.money(s.net + fee)}',
                next,
              ),
      ),
    );
  }
}

class OrderView extends StatefulWidget {
  final String id;
  final bool success;
  const OrderView(this.id, {this.success = false, super.key});
  @override
  State<OrderView> createState() => _OrderViewState();
}

int statusIndex(Data o) =>
    DateTime.now().difference(DateTime.parse(o['at'])).inMinutes.clamp(0, 3);
String statusText(BuildContext c, int i) => [
  c.tr('Заказ принят', 'Қабылданды', 'Confirmed'),
  c.tr('Сборка', 'Жиналуда', 'Packing'),
  c.tr('В пути', 'Жолда', 'In transit'),
  c.tr('Доставлен', 'Жеткізілді', 'Delivered'),
][i];

class _OrderViewState extends State<OrderView> {
  late final confetti = ConfettiController(
    duration: const Duration(seconds: 2),
  );
  @override
  void initState() {
    super.initState();
    if (widget.success) confetti.play();
  }

  @override
  void dispose() {
    confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final o = s.orders.where((e) => e['id'] == widget.id).firstOrNull;
    if (o == null)
      return Screen(
        'SoleVault',
        Empty(
          t('Заказ не найден', 'Табылмады', 'Order not found'),
          tap: () => c.go('/catalog'),
        ),
      );
    return Screen(
      widget.success ? 'SoleVault' : t('Заказ', 'Тапсырыс', 'Order'),
      Stack(
        children: [
          ListView(
            padding: pad,
            children: [
              if (widget.success) ...[
                Icon(
                  Icons.check_circle_rounded,
                  size: 92,
                  color: c.palette.accent,
                ).animate().scale(duration: 660.ms, curve: Curves.elasticOut),
                Text(
                  t('Заказ оформлен', 'Тапсырыс қабылданды', 'Order confirmed'),
                  textAlign: TextAlign.center,
                  style: c.type.headlineMedium,
                ),
                gap,
              ],
              Text(widget.id, style: c.type.titleMedium),
              Text(dateText(DateTime.parse(o['at']))),
              gap,
              Glass(
                child: StreamBuilder(
                  stream: Stream.periodic(
                    const Duration(seconds: 10),
                    (i) => i,
                  ),
                  builder: (c, _) => Column(
                    children: [
                      for (int i = 0; i < 4; i++)
                        ListTile(
                          leading: Icon(
                            i <= statusIndex(o)
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: i <= statusIndex(o)
                                ? c.palette.accent
                                : null,
                          ),
                          title: Text(statusText(c, i)),
                        ),
                      Text(
                        t(
                          'Демо · обновление каждую минуту',
                          'Демо · минут сайын',
                          'Demo · one step per minute',
                        ),
                        style: c.type.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              gap,
              Text(addressText(o['address'])),
              Text(
                '${deliveryName(c, Delivery.values.byName(o["delivery"]))} · ${paymentName(c, PaymentMethod.values.byName(o["method"]))}',
              ),
              for (final item in rows(o, 'items'))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: SizedBox(
                    width: 64,
                    height: 56,
                    child: Picture(item['image']),
                  ),
                  title: Text('${item["brand"]} ${item["model"]}'),
                  subtitle: Text(
                    '${item["color"]} · EU ${item["size"]} × ${item["qty"]}',
                  ),
                  onTap: () => c.push('/shoe/${item["product"]}'),
                ),
              Text(
                '${t("Доставка", "Жеткізу", "Shipping")} · ${c.money(o["shipping"])}    −${c.money(o["discount"])}',
              ),
              gap,
              Text(c.money(o['total']), style: c.type.headlineMedium),
              gap,
              ActionButton(t('Повторить заказ', 'Қайталау', 'Reorder'), () {
                int missed = 0;
                for (final item in rows(o, 'items')) {
                  try {
                    if (!c.shop.add(s.line(item))) missed++;
                  } catch (_) {
                    missed++;
                  }
                }
                if (missed > 0)
                  c.say(
                    '${t("Недоступно", "Қолжетімсіз", "Unavailable")} · $missed',
                  );
                c.go('/bag');
              }),
              TextButton(
                onPressed: () => c.go('/'),
                child: Text(t('На главную', 'Басты бет', 'Home')),
              ),
            ],
          ),
          if (widget.success)
            Align(
              alignment: Alignment.topCenter,
              child: IgnorePointer(
                child: ConfettiWidget(
                  confettiController: confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  numberOfParticles: 18,
                  gravity: .18,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
