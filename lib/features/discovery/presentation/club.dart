import 'dart:math' as math;
import '../../../core/presentation/ui.dart';
import '../../catalog/presentation/cards.dart';

class MatchPage extends StatefulWidget {
  const MatchPage({super.key});
  @override
  State<MatchPage> createState() => _MatchState();
}

class _MatchState extends State<MatchPage> {
  Category? category;
  late List<Sneaker> deck = context.s.products.toList()..shuffle();
  int at = 0;
  void restart(Category? v) {
    setState(() {
      category = v;
      deck =
          context.s.products.where((p) => v == null || p.category == v).toList()
            ..shuffle();
      at = 0;
    });
  }

  void vote(bool like) {
    if (at >= deck.length) return;
    final p = deck[at];
    if (like && !context.s.likes.contains(p.id)) {
      context.shop.toggle('likes', p.id);
    }
    setState(() => at++);
  }

  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    final p = at < deck.length ? deck[at] : null;
    return Screen(
      'Sneaker Match',
      Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                for (final v in <Category?>[null, ...Category.values])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(v?.name ?? t('Всё', 'Бәрі', 'All')),
                      selected: category == v,
                      onSelected: (_) => restart(v),
                    ),
                  ),
              ],
            ),
          ),
          if (p == null)
            Expanded(
              child: Center(
                child: ActionButton(
                  t('Ещё раз', 'Қайталау', 'Shuffle again'),
                  () => restart(category),
                  icon: Icons.refresh,
                ),
              ),
            )
          else ...[
            sm,
            Text(
              '${at + 1} / ${deck.length} · ${t("Вправо — в избранное", "Оңға — таңдау", "Swipe right to save")}',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Dismissible(
                  key: ValueKey(p.id),
                  resizeDuration: null,
                  direction: DismissDirection.horizontal,
                  onDismissed: (d) => vote(d == DismissDirection.startToEnd),
                  background: const Align(
                    alignment: Alignment.centerLeft,
                    child: Icon(
                      Icons.favorite,
                      color: Colors.pinkAccent,
                      size: 60,
                    ),
                  ),
                  secondaryBackground: const Align(
                    alignment: Alignment.centerRight,
                    child: Icon(Icons.close_rounded, size: 60),
                  ),
                  child: GestureDetector(
                    onTap: () => details(c, p, tag: 'match-${p.id}'),
                    child: Glass(
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: Picture(
                                  p.variants.first.photos.first.toString(),
                                  hero: 'match-${p.id}',
                                ),
                              ),
                            ),
                          ),
                          sm,
                          Flexible(
                            fit: FlexFit.loose,
                            flex: 0,
                            child: Text(
                              p.title,
                              style: c.type.titleLarge,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          sm,
                          Text(c.money(p.price)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton.filledTonal(
                  iconSize: 36,
                  onPressed: () => vote(false),
                  icon: const Icon(Icons.close),
                ),
                IconButton.filled(
                  iconSize: 36,
                  onPressed: () => vote(true),
                  icon: const Icon(Icons.favorite),
                ),
              ],
            ),
            gap,
          ],
        ],
      ),
    );
  }
}

class ComparePage extends StatelessWidget {
  const ComparePage({super.key});
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state,
        t = c.tr,
        pairs = s.compare.map(s.shoe).toList();
    Widget row(String label, String Function(Sneaker) value) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 26),
        Text(label, style: c.type.bodySmall),
        sm,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final p in pairs)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(value(p), style: c.type.labelLarge),
                ),
              ),
          ],
        ),
      ],
    );
    return Screen(
      t('Сравнение', 'Салыстыру', 'Compare'),
      ListView(
        padding: pad,
        children: [
          if (pairs.isNotEmpty)
            Glass(
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final p in pairs)
                        Expanded(
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: () => details(c, p),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Picture(
                                      p.variants.first.photos.first.toString(),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => c.shop.toggle('compare', p.id),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  row(t('Модель', 'Модель', 'Model'), (p) => p.title),
                  row(t('Цена', 'Бағасы', 'Price'), (p) => c.money(p.price)),
                  row(
                    t('Рейтинг', 'Баға', 'Rating'),
                    (p) => '★ ${p.rating.mean.toStringAsFixed(1)}',
                  ),
                  row(
                    t('Категория', 'Санат', 'Category'),
                    (p) => p.category.name,
                  ),
                  row(
                    'EU',
                    (p) =>
                        (p.variants
                                .expand(
                                  (v) => v.stock.entries
                                      .where((e) => e.value > 0)
                                      .map((e) => e.key),
                                )
                                .toSet()
                                .toList()
                              ..sort())
                            .join(' · '),
                  ),
                  row(
                    t('Цвета', 'Түстер', 'Colors'),
                    (p) => p.variants.map((v) => v.name).join(', '),
                  ),
                  row(
                    t('Описание', 'Сипаттама', 'Description'),
                    (p) => p.description,
                  ),
                ],
              ),
            ),
          if (pairs.length < 2) ...[
            BlockTitle(t('Выберите пару', 'Жұп таңдаңыз', 'Choose a pair')),
            for (final p in s.products.where((e) => !pairs.contains(e)))
              ListTile(
                title: Text(p.title),
                subtitle: Text(c.money(p.price)),
                trailing: const Icon(Icons.add),
                onTap: () => c.shop.toggle('compare', p.id),
              ),
          ],
        ],
      ),
    );
  }
}

const rewards = [5, 10, 7, 15, 5, 20, 8, 12];

class Daily extends StatefulWidget {
  const Daily({super.key});
  @override
  State<Daily> createState() => _DailyState();
}

class _DailyState extends State<Daily> {
  late double turns =
      -((context.s.data["wheel"] as int?) ?? 0) / rewards.length;
  bool spinning = false;
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    if (s.products.isEmpty) return const SizedBox();
    final used = s.data['rewardDay'] == dayKey(DateTime.now());
    final p = s.daily;
    return Screen(
      t('Приз дня', 'Күн сыйы', 'Daily reward'),
      ListView(
        padding: pad,
        children: [
          Text('Sneaker of the Day', style: c.type.headlineMedium),
          gap,
          SizedBox(
            height: cardHeight(c) - 120,
            child: ProductCard(p, 'daily', row: true),
          ),
          gap,
          const Icon(Icons.arrow_drop_down, size: 44),
          Center(
            child: AnimatedRotation(
              turns: turns,
              curve: Curves.easeOutQuart,
              duration: const Duration(milliseconds: 3300),
              onEnd: () {
                if (mounted) setState(() => spinning = false);
              },
              child: CustomPaint(
                size: const Size(270, 270),
                painter: _Wheel(c.type.titleMedium!),
              ),
            ),
          ),
          gap,
          if (!used || spinning)
            ActionButton(
              spinning
                  ? '•••'
                  : t('Крутить колесо', 'Айналдыру', 'Spin the wheel'),
              spinning
                  ? null
                  : () {
                      final i = math.Random.secure().nextInt(rewards.length);
                      setState(() {
                        spinning = true;
                        turns = 5 - i / rewards.length;
                      });
                      c.shop.patch({
                        'rewardDay': dayKey(DateTime.now()),
                        'prize': rewards[i],
                        'rewardUsed': false,
                        'wheel': i,
                      });
                    },
              icon: Icons.casino_outlined,
            )
          else if (s.prize > 0) ...[
            Text(
              'DAILY   −${s.prize}%',
              textAlign: TextAlign.center,
              style: c.type.headlineMedium,
            ),
            sm,
            ActionButton(
              t('Применить к корзине', 'Себетке қолдану', 'Apply to bag'),
              () {
                c.shop.coupon('DAILY');
                c.go('/bag');
              },
            ),
          ] else
            Text(
              t(
                'Скидка использована. Возвращайтесь завтра!',
                'Ертең оралыңыз!',
                'Come back tomorrow!',
              ),
              textAlign: TextAlign.center,
            ),
          sm,
          Text(
            t(
              'Одна попытка в день. Скидка на один заказ до полуночи. Промокоды не суммируются.',
              'Күніне бір рет. Жеңілдік түн ортасына дейін бір тапсырысқа беріледі.',
              'Once daily. One order before midnight. Codes do not stack.',
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _Wheel extends CustomPainter {
  final TextStyle style;
  _Wheel(this.style);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero), r = size.shortestSide / 2;
    canvas.translate(center.dx, center.dy);
    const colors = [
      Color(0xffb8ff68),
      Color(0xff4236a5),
      Color(0xff0b6977),
      Color(0xff202742),
    ];
    for (final (i, value) in rewards.indexed) {
      final a = 2 * math.pi / rewards.length;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r),
        -math.pi / 2 - a / 2,
        a,
        true,
        Paint()..color = colors[i % 4],
      );
      final label = TextPainter(
        text: TextSpan(
          text: '$value%',
          style: style.copyWith(
            color: i % 4 == 0 ? Colors.black : Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(-label.width / 2, -r * .78));
      canvas.rotate(a);
    }
    canvas.drawCircle(Offset.zero, 26, Paint()..color = Colors.white);
    canvas.drawCircle(Offset.zero, 19, Paint()..color = colors[1]);
  }

  @override
  bool shouldRepaint(_Wheel old) => old.style != style;
}
