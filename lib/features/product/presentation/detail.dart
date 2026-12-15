import 'dart:math' as math;
import '../../../core/presentation/ui.dart';
import '../../cart/domain/bag.dart';
import '../../catalog/presentation/cards.dart';
import '../../reviews/presentation/reviews.dart';
import 'spin.dart';

int? sizeFor(double cm) {
  const table = [
    22.5,
    23.2,
    23.9,
    24.5,
    25.2,
    25.9,
    26.5,
    27.2,
    27.9,
    28.5,
    29.2,
  ];
  final i = table.indexWhere((x) => cm <= x);
  return cm < 22 || i < 0 ? null : 36 + i;
}

class Fit extends StatefulWidget {
  final Colorway variant;
  const Fit(this.variant, {super.key});
  @override
  State<Fit> createState() => _FitState();
}

class _FitState extends State<Fit> {
  int? n;
  @override
  Widget build(BuildContext c) {
    final t = c.tr, available = n != null && widget.variant.available(n!);
    return AlertDialog(
      scrollable: true,
      title: Text(t('Подбор размера', 'Өлшем таңдау', 'Size finder')),
      content: Column(
        children: [
          Text(
            t(
              'Измерьте обе стопы от пятки до длинного пальца. Укажите большую длину.',
              'Екі табанды өлшеп, үлкен мәнді енгізіңіз.',
              'Measure both feet heel to toe. Enter the longer measurement.',
            ),
          ),
          gap,
          TextField(
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => setState(
              () => n = sizeFor(double.tryParse(v.replaceAll(',', '.')) ?? 0),
            ),
            decoration: const InputDecoration(labelText: '22–29.2 cm'),
          ),
          gap,
          Text(
            n == null
                ? 'EU 36–46'
                : '≈ EU $n · ${available ? t("В наличии", "Бар", "Available") : t("Нет в наличии", "Жоқ", "Sold out")}',
          ),
          Text(
            t(
              'Посадка зависит от модели.',
              'Өлшем модельге байланысты.',
              'Fit varies by model.',
            ),
            style: c.type.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: Text(t('Закрыть', 'Жабу', 'Close')),
        ),
        if (available)
          FilledButton(
            onPressed: () => Navigator.pop(c, n),
            child: Text('EU $n'),
          ),
      ],
    );
  }
}

class Detail extends StatefulWidget {
  final Sneaker shoe;
  final String? variant, hero;
  const Detail(this.shoe, {this.variant, this.hero, super.key});
  @override
  State<Detail> createState() => _DetailState();
}

class _DetailState extends State<Detail> {
  final target = GlobalKey(), source = GlobalKey();
  Sneaker get p => widget.shoe;
  late Colorway color =
      p.variants.where((v) => v.id == widget.variant).firstOrNull ??
      p.variants.first;
  int? size;
  bool spin = false;
  int index = 0;
  void add() {
    final c = context;
    if (size == null) {
      c.say(c.tr('Выберите размер', 'Өлшем таңдаңыз', 'Select a size'));
      return;
    }
    if (!c.shop.add(BagItem(shoe: p, variantId: color.id, size: size!))) {
      c.say(c.tr('Достигнут остаток', 'Қойма шегі', 'Stock limit reached'));
      return;
    }
    final overlay = Overlay.of(c);
    final a = source.currentContext?.findRenderObject() as RenderBox?;
    final b = target.currentContext?.findRenderObject() as RenderBox?;
    if (a == null || b == null || MediaQuery.disableAnimationsOf(c)) return;
    final start = a.localToGlobal(a.size.center(Offset.zero)),
        end = b.localToGlobal(b.size.center(Offset.zero));
    final url = color.photos.first.toString();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => TweenAnimationBuilder<double>(
        duration: 640.ms,
        tween: Tween(begin: 0, end: 1),
        onEnd: () {
          entry.remove();
          entry.dispose();
        },
        builder: (_, v, child) {
          final position =
              Offset.lerp(start, end, v)! -
              Offset(0, 100 * math.sin(v * math.pi));
          final side = 74 - 56 * v;
          return Positioned(
            left: position.dx - side / 2,
            top: position.dy - side / 2,
            width: side,
            height: side,
            child: IgnorePointer(child: child),
          );
        },
        child: Picture(url, radius: 30),
      ),
    );
    overlay.insert(entry);
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final selected = s.compare.contains(p.id);
    final similar = s.products.where(
      (v) => v.id != p.id && (v.brand == p.brand || v.category == p.category),
    );
    return Screen(
      p.brand,
      ListView(
        padding: pad,
        children: [
          SizedBox(
            height:
                MediaQuery.sizeOf(c).width.clamp(260.0, 420.0).toDouble() * .86,
            child: spin
                ? Turntable(p, color)
                : PageView.builder(
                    key: ValueKey(color.id),
                    itemCount: color.photos.length,
                    onPageChanged: (n) => setState(() => index = n),
                    itemBuilder: (c, i) => GestureDetector(
                      onTap: () => showDialog(
                        context: c,
                        builder: (c) => Dialog.fullscreen(
                          backgroundColor: Colors.black,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              InteractiveViewer(
                                maxScale: 5,
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Picture(
                                      color.photos[i].toString(),
                                      radius: 0,
                                    ),
                                  ),
                                ),
                              ),
                              const Positioned(
                                top: 32,
                                right: 12,
                                child: CloseButton(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                      child: InteractiveViewer(
                        maxScale: 3,
                        child: Picture(
                          color.photos[i].toString(),
                          hero: i == 0 ? widget.hero : null,
                          label: p.title,
                        ),
                      ),
                    ),
                  ),
          ),
          Row(
            children: [
              Text(
                spin ? '360°' : '0${index + 1} / 03',
                style: c.type.labelLarge,
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() {
                  spin = !spin;
                  index = 0;
                }),
                icon: Icon(
                  spin ? Icons.photo_library_outlined : Icons.threesixty,
                ),
                label: Text(spin ? t('Фото', 'Фото', 'Photos') : '360°'),
              ),
              Heart(p.id),
            ],
          ),
          Text(p.model, style: c.type.headlineMedium),
          sm,
          Wrap(
            spacing: 14,
            children: [
              Text(c.money(p.price), style: c.type.titleLarge),
              if (p.discountPercent > 0)
                Text(
                  c.money(p.originalPrice),
                  style: c.type.bodyMedium!.copyWith(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              Text('★ ${p.rating.mean.toStringAsFixed(1)}'),
            ],
          ),
          if (p.tag == Label.limited) ...[sm, const Countdown()],
          gap,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final v in p.variants)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: Color(v.tone.argb)),
                  label: Text(v.name),
                  selected: v == color,
                  onSelected: (_) => setState(() {
                    color = v;
                    index = 0;
                    if (!v.available(size ?? 0)) size = null;
                  }),
                ),
            ],
          ),
          Row(
            children: [
              Text('EU', style: c.type.titleLarge),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  final n = await showDialog<int>(
                    context: c,
                    builder: (_) => Fit(color),
                  );
                  if (n != null && mounted) setState(() => size = n);
                },
                icon: const Icon(Icons.straighten),
                label: Text(t('Подбор размера', 'Өлшем таңдау', 'Size finder')),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: [
              for (final e in color.stock.entries)
                ChoiceChip(
                  showCheckmark: false,
                  selected: size == e.key,
                  label: Text(
                    '${e.key}',
                    style: TextStyle(
                      decoration: e.value == 0
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  onSelected: e.value == 0
                      ? null
                      : (_) => setState(() => size = e.key),
                ),
            ],
          ),
          if (size != null)
            Text(
              '${t("Осталось", "Қалды", "In stock")} · ${color.stock[size]}',
            ),
          gap,
          Text(p.description),
          OutlinedButton.icon(
            icon: Icon(selected ? Icons.check_circle : Icons.balance),
            onPressed: () {
              if (selected) {
                c.push('/compare');
              } else {
                c.shop.toggle('compare', p.id);
              }
            },
            label: Text(
              selected
                  ? t('Открыть сравнение', 'Салыстыруды ашу', 'Open comparison')
                  : t('Добавить к сравнению', 'Салыстыруға қосу', 'Compare'),
            ),
          ),
          Shelf(
            t('Похожие модели', 'Ұқсас үлгілер', 'You may also like'),
            'near-${p.id}',
            similar,
          ),
          Ratings(p),
        ],
      ),
      actions: [
        if (!c.canPop())
          IconButton(
            onPressed: () => c.go("/"),
            icon: const Icon(Icons.home_outlined),
          ),
        BagIcon(target: target),
      ],
      bottom: Container(
        key: source,
        child: ActionButton(
          '${t("В корзину", "Себетке", "Add to bag")} · ${c.money(p.price)}',
          add,
          icon: Icons.add_shopping_cart,
        ),
      ),
    );
  }
}
