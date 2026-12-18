import 'dart:convert';
import '../../../core/presentation/ui.dart';
import '../../../theme/appearance_cubit.dart';
import '../../auth/presentation/gate.dart';
import '../../checkout/presentation/checkout.dart';
import '../../checkout/presentation/payment_form.dart';
import '../../reviews/presentation/reviews.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final entries = [
      (
        Icons.inventory_2_outlined,
        t('Мои заказы', 'Тапсырыстарым', 'Orders'),
        '/orders',
      ),
      (
        Icons.favorite_outline,
        t('Избранное', 'Таңдаулылар', 'Favorites'),
        '/favorites',
      ),
      (
        Icons.reviews_outlined,
        t('Мои отзывы', 'Пікірлерім', 'My reviews'),
        '/reviews',
      ),
      (
        Icons.location_on_outlined,
        t('Адреса', 'Мекенжайлар', 'Addresses'),
        '/addresses',
      ),
      (
        Icons.credit_card,
        t('Способы оплаты', 'Төлем әдістері', 'Payment methods'),
        '/cards',
      ),
      (
        Icons.notifications_outlined,
        t('Уведомления', 'Хабарламалар', 'Notifications'),
        '/notifications',
      ),
      (
        Icons.casino_outlined,
        t('Приз дня', 'Күн сыйы', 'Daily spin'),
        '/daily',
      ),
      (Icons.tune, t('Настройки', 'Баптаулар', 'Settings'), '/settings'),
      (
        Icons.support_agent,
        t('Помощь и FAQ', 'Көмек', 'Support & FAQ'),
        '/help',
      ),
    ];
    return Screen(
      t('Профиль', 'Профиль', 'Profile'),
      ListView(
        padding: pad,
        children: [
          Glass(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final img = await pick(c);
                        if (c.mounted && img != null) {
                          c.shop.patch({'avatar': img});
                        }
                      },
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 38,
                            backgroundColor: c.palette.accent,
                            foregroundColor: c.palette.onAccent,
                            backgroundImage: s.data['avatar'] == null
                                ? null
                                : MemoryImage(base64Decode(s.data['avatar'])),
                            child: s.data['avatar'] == null
                                ? Text(
                                    s.name.characters.first,
                                    style: const TextStyle(fontSize: 32),
                                  )
                                : null,
                          ),
                          const Positioned(
                            bottom: 0,
                            right: 0,
                            child: CircleAvatar(
                              radius: 13,
                              child: Icon(Icons.camera_alt, size: 15),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.name, style: c.type.titleLarge),
                          Text(
                            s.user.email ??
                                t('Гостевой профиль', 'Қонақ', 'Guest'),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            s.loyalty.tier.name.toUpperCase(),
                            style: c.type.labelSmall!.copyWith(
                              color: c.palette.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () async {
                        var name = s.name;
                        final value = await showDialog<String>(
                          context: c,
                          builder: (d) => AlertDialog(
                            title: Text(t('Имя', 'Аты', 'Name')),
                            content: TextFormField(
                              initialValue: name,
                              maxLength: 36,
                              onChanged: (v) => name = v.trim(),
                            ),
                            actions: [
                              FilledButton(
                                onPressed: () {
                                  if (name.length >= 2) Navigator.pop(d, name);
                                },
                                child: const Text('OK'),
                              ),
                            ],
                          ),
                        );
                        if (c.mounted && value != null) {
                          c.shop.patch({'name': value});
                        }
                      },
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
                gap,
                Text(
                  '${s.loyalty.points} ${t("баллов", "ұпай", "points")} · 1%',
                ),
                sm,
                LinearProgressIndicator(
                  value: s.loyalty.progress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(12),
                ),
                sm,
                Text(
                  s.spend >= 500000
                      ? 'ELITE'
                      : '${t('До уровня', 'Келесі деңгей', 'Next tier')} ${s.spend < 150000 ? "PLUS" : "ELITE"} · ${c.money((s.spend < 150000 ? 150000 : 500000) - s.spend)}',
                ),
                const Divider(height: 28),
                Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    Text(
                      '${t("Потрачено", "Жұмсалды", "Spent")} · ${c.money(s.spend)}',
                    ),
                    Text(
                      '${t("Любимый бренд", "Сүйікті бренд", "Favorite brand")} · ${s.favoriteBrand}',
                    ),
                  ],
                ),
              ],
            ),
          ),
          gap,
          Glass(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (icon, label, path) in entries)
                  ListTile(
                    leading: Icon(icon),
                    title: Text(label),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () =>
                        path == '/favorites' ? c.go(path) : c.push(path),
                  ),
              ],
            ),
          ),
          gap,
          OutlinedButton.icon(
            onPressed: () async {
              if (await confirm(
                    c,
                    t('Выйти из аккаунта?', 'Шығасыз ба?', 'Sign out?'),
                  ) &&
                  c.mounted) {
                try {
                  await c.read<GateCubit>().logout();
                } catch (_) {
                  if (c.mounted) {
                    c.say(t('Ошибка выхода', 'Қате', 'Sign-out failed'));
                  }
                }
              }
            },
            icon: const Icon(Icons.logout),
            label: Text(t('Выйти', 'Шығу', 'Sign out')),
          ),
        ],
      ),
      back: false,
    );
  }
}

class ProfileSection extends StatefulWidget {
  final String name;
  const ProfileSection(this.name, {super.key});
  @override
  State<ProfileSection> createState() => _Section();
}

class _Section extends State<ProfileSection> {
  @override
  void initState() {
    super.initState();
    if (widget.name == 'notifications') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.shop.patch({'read': context.s.notices.length});
      });
    }
  }

  Future<void> card(BuildContext c) async {
    final form = GlobalKey<FormState>();
    Data mask = {};
    await showModalBottomSheet(
      context: c,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (m) => SingleChildScrollView(
        padding: pad.add(
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(m).bottom),
        ),
        child: Form(
          key: form,
          child: Column(
            children: [
              PaymentForm((v) => mask = v, offerSave: false),
              ActionButton(
                c.tr('Добавить карту', 'Карта қосу', 'Add card'),
                () {
                  if (!form.currentState!.validate()) return;
                  c.shop.remember('cards', {
                    'id': '${mask["type"]}${mask["last"]}',
                    'type': mask['type'],
                    'last': mask['last'],
                  });
                  Navigator.pop(m);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final key = widget.name;
    final titles = {
      'orders': t('Мои заказы', 'Тапсырыстар', 'Orders'),
      'reviews': t('Мои отзывы', 'Пікірлер', 'My reviews'),
      'addresses': t('Адреса', 'Мекенжайлар', 'Addresses'),
      'cards': t('Способы оплаты', 'Төлем әдістері', 'Payment methods'),
      'notifications': t('Уведомления', 'Хабарламалар', 'Notifications'),
      'settings': t('Настройки', 'Баптаулар', 'Settings'),
      'help': t('Поддержка', 'Көмек', 'Support'),
    };
    Widget list(List<Widget> children) =>
        ListView(padding: pad, children: children);
    Widget select(
      String label,
      String field,
      List<String> values,
      List<String> labels,
      String selected,
    ) => ListTile(
      title: Text(label),
      trailing: DropdownButton<String>(
        value: selected,
        items: [
          for (final (i, v) in values.indexed)
            DropdownMenuItem(value: v, child: Text(labels[i])),
        ],
        onChanged: (v) => c.shop.patch({field: v}),
      ),
    );
    Widget content() {
      if (key == 'settings') {
        return list([
          Glass(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  title: Text(t('Тема', 'Тақырып', 'Theme')),
                  trailing: DropdownButton<ThemeMode>(
                    value: c.watch<AppearanceCubit>().state,
                    items: [
                      for (final mode in ThemeMode.values)
                        DropdownMenuItem(
                          value: mode,
                          child: Text(
                            [
                              t('Системная', 'Жүйелік', 'System'),
                              t('Светлая', 'Жарық', 'Light'),
                              t('Тёмная', 'Қараңғы', 'Dark'),
                            ][mode.index],
                          ),
                        ),
                    ],
                    onChanged: (v) => c.read<AppearanceCubit>().setMode(v!),
                  ),
                ),
                select(
                  t('Язык', 'Тіл', 'Language'),
                  'language',
                  ['ru', 'kz', 'en'],
                  ['Русский', 'Қазақша', 'English'],
                  s.language,
                ),
                select(
                  t('Валюта', 'Валюта', 'Currency'),
                  'currency',
                  ['KZT', 'USD', 'EUR'],
                  ['KZT', 'USD', 'EUR'],
                  s.currency,
                ),
                SwitchListTile(
                  title: Text(
                    t(
                      'Уведомления о дропах',
                      'Жаңа топтама',
                      'Drop notifications',
                    ),
                  ),
                  value: s.alerts,
                  onChanged: (v) => c.shop.patch({'alerts': v}),
                ),
              ],
            ),
          ),
          gap,
          Text(
            t(
              'Демо-курс · 1 USD = 500 ₸ · 1 EUR = 550 ₸. Расчёты в тенге.',
              'Сынақ бағамы · 1 USD = 500 ₸ · 1 EUR = 550 ₸',
              'Demo exchange rates · 1 USD = 500 ₸ · 1 EUR = 550 ₸',
            ),
          ),
        ]);
      }
      if (key == 'help') {
        return list([
          for (final pair in [
            (
              t(
                'Как выбрать размер?',
                'Өлшемді қалай таңдаймын?',
                'Which size?',
              ),
              t(
                'Измерьте обе стопы и откройте подбор размера у товара.',
                'Табан ұзындығын тауар бетіндегі көмекшіге енгізіңіз.',
                'Measure both feet and use the size finder on the product page.',
              ),
            ),
            (
              t('Когда доставят?', 'Жеткізу уақыты', 'When is delivery?'),
              t(
                'В демоверсии статус меняется раз в минуту. Реальных отправлений нет.',
                'Күйі минут сайын өзгереді. Нақты жеткізу жоқ.',
                'Simulated status changes every minute. No physical delivery.',
              ),
            ),
            (
              t(
                'Как получить баллы?',
                'Ұпай қалай беріледі?',
                'How to earn points?',
              ),
              t(
                'Начисляем 1% от суммы заказа. Уровни Plus и Elite открываются после 150 000 и 500 000 ₸.',
                'Әр тапсырыстан 1%. Plus — 150 000 ₸, Elite — 500 000 ₸.',
                'Earn 1% per order. Plus at 150,000 ₸ and Elite at 500,000 ₸.',
              ),
            ),
            (
              t('Как вернуть деньги?', 'Қайтару', 'Refunds'),
              t(
                'Средства не списываются. Вводите только тестовые реквизиты.',
                'Төлем жасалмайды. Сынақ картасын қолданыңыз.',
                'No charges are made. Use test credentials only.',
              ),
            ),
            (
              t('Обратиться в поддержку', 'Қолдау қызметі', 'Contact support'),
              t(
                'Для разбора заказа сохраните номер из истории. В этой локальной версии нет связи с оператором.',
                'Тапсырыс нөмірін сақтаңыз. Онлайн оператор жоқ.',
                'Keep the order ID from history. No live agent in this local build.',
              ),
            ),
          ])
            ExpansionTile(
              title: Text(pair.$1),
              children: [ListTile(title: Text(pair.$2))],
            ),
        ]);
      }
      if (key == 'addresses' || key == 'cards') {
        final address = key == 'addresses';
        return list([
          for (final e in rows(s.data, key))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Glass(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(
                    address ? Icons.pin_drop_outlined : Icons.credit_card,
                  ),
                  title: Text(
                    address
                        ? addressText(e)
                        : '${e["type"]}   •••• ${e["last"]}',
                  ),
                  onTap: address ? () => editAddress(c, e) : null,
                  trailing: IconButton(
                    onPressed: () async {
                      if (await confirm(
                            c,
                            t('Удалить?', 'Өшіру керек пе?', 'Remove?'),
                          ) &&
                          c.mounted) {
                        c.shop.patch({
                          key: rows(
                            c.s.data,
                            key,
                          ).where((v) => v['id'] != e['id']).toList(),
                        });
                      }
                    },
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              ),
            ),
          if (rows(s.data, key).isEmpty)
            Empty(
              t('Здесь пока пусто', 'Әзірге бос', 'Nothing saved'),
              icon: address ? Icons.home_outlined : Icons.credit_card,
            ),
          ActionButton(t('Добавить', 'Қосу', 'Add'), () {
            if (address) {
              editAddress(c);
            } else {
              card(c);
            }
          }, icon: Icons.add),
        ]);
      }
      if (rows(s.data, key).isEmpty) {
        return Empty(
          t('Здесь пока пусто', 'Әзірге бос', 'Nothing here yet'),
          tap: () => c.go('/catalog'),
          icon: Icons.inbox_outlined,
        );
      }
      if (key == 'reviews') {
        return list([
          for (final e in s.reviews) ...[
            Text(s.shoe(e['product']).title, style: c.type.titleMedium),
            sm,
            ReviewCard(e),
          ],
        ]);
      }
      if (key == 'orders') {
        return StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 15), (i) => i),
          builder: (c, _) => list([
            for (final o in s.orders)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Glass(
                  padding: EdgeInsets.zero,
                  child: ListTile(
                    title: Text(
                      '${c.money(o["total"])} · ${statusText(c, statusIndex(o))}',
                    ),
                    subtitle: Text(
                      '${o["id"]} · ${dateText(DateTime.parse(o["at"]))}',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => c.push('/order/${o["id"]}'),
                  ),
                ),
              ),
          ]),
        );
      }
      return list([
        for (final e in s.notices)
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(
              e['kind'] == 'drop'
                  ? t(
                      'Новый дроп доступен',
                      'Жаңа топтама',
                      'New drop available',
                    )
                  : '${t("Заказ принят", "Қабылданды", "Confirmed")} · ${e["id"]}',
            ),
            subtitle: Text(dateText(DateTime.parse(e['at']))),
            onTap: () => c.push(
              e['kind'] == 'drop'
                  ? '/shoe/${e["product"]}'
                  : '/order/${e["id"]}',
            ),
          ),
      ]);
    }

    return Screen(titles[key]!, content());
  }
}
