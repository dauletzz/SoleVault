import 'dart:async';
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
    final t = c.tr;

    final available = n != null && widget.variant.available(n!);

    return AlertDialog(
      scrollable: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Row(
        children: [
          Icon(Icons.straighten_rounded, color: c.palette.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text(t('Подбор размера', 'Өлшем таңдау', 'Size finder')),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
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
            onChanged: (value) {
              final cm = double.tryParse(value.trim().replaceAll(',', '.'));

              setState(() {
                n = cm == null ? null : sizeFor(cm);
              });
            },
            decoration: InputDecoration(
              labelText: t('Длина стопы', 'Табан ұзындығы', 'Foot length'),
              hintText: '26.5',
              suffixText: 'cm',
              prefixIcon: const Icon(Icons.straighten_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          gap,
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Container(
              key: ValueKey(n),
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: c.palette.accent.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Text(
                    n == null ? 'EU 36–46' : 'EU $n',
                    style: c.type.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    n == null
                        ? '22–29.2 cm'
                        : available
                        ? t('В наличии', 'Бар', 'Available')
                        : t('Нет в наличии', 'Жоқ', 'Sold out'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          gap,
          Text(
            t(
              'Посадка зависит от модели.',
              'Өлшем модельге байланысты.',
              'Fit varies by model.',
            ),
            style: c.type.bodySmall,
            textAlign: TextAlign.center,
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
            child: Text('${t("Выбрать", "Таңдау", "Select")} EU $n'),
          ),
      ],
    );
  }
}

class Detail extends StatefulWidget {
  final Sneaker shoe;
  final String? variant;
  final String? hero;

  const Detail(this.shoe, {this.variant, this.hero, super.key});

  @override
  State<Detail> createState() => _DetailState();
}

class _DetailState extends State<Detail> {
  final GlobalKey target = GlobalKey();
  final GlobalKey source = GlobalKey();

  Sneaker get p => widget.shoe;

  late Colorway color =
      p.variants.where((v) => v.id == widget.variant).firstOrNull ??
      p.variants.first;

  int? size;

  bool spin = false;
  bool added = false;

  int index = 0;

  Timer? _addedTimer;

  OverlayEntry? _flight;

  @override
  void dispose() {
    _addedTimer?.cancel();

    _flight?.remove();
    _flight?.dispose();
    _flight = null;

    super.dispose();
  }

  void _selectColor(Colorway variant) {
    if (variant.id == color.id) return;

    _addedTimer?.cancel();

    setState(() {
      color = variant;
      index = 0;
      added = false;

      if (!variant.available(size ?? 0)) {
        size = null;
      }
    });
  }

  void _toggleStudio() {
    setState(() {
      spin = !spin;
      index = 0;
    });
  }

  void _openPhoto(int photoIndex) {
    final url = color.photos[photoIndex].toString();

    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (c) {
        return Dialog.fullscreen(
          backgroundColor: const Color(0xFF0B1020),
          child: SafeArea(
            child: Stack(
              fit: StackFit.expand,
              children: [
                InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: Picture(url, radius: 0, label: p.title),
                    ),
                  ),
                ),
                const Positioned(
                  top: 12,
                  right: 12,
                  child: CloseButton(color: Colors.white),
                ),
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: Text(
                    p.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void add() {
    final c = context;

    if (size == null) {
      c.say(c.tr('Выберите размер', 'Өлшем таңдаңыз', 'Select a size'));

      return;
    }

    if (!color.available(size!)) {
      c.say(c.tr('Размер недоступен', 'Өлшем қолжетімсіз', 'Size unavailable'));

      return;
    }

    final success = c.shop.add(
      BagItem(shoe: p, variantId: color.id, size: size!),
    );

    if (!success) {
      c.say(c.tr('Достигнут остаток', 'Қойма шегі', 'Stock limit reached'));

      return;
    }

    _addedTimer?.cancel();

    setState(() {
      added = true;
    });

    _addedTimer = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;

      setState(() {
        added = false;
      });
    });

    if (MediaQuery.disableAnimationsOf(c)) return;

    final overlay = Overlay.of(c);

    final a = source.currentContext?.findRenderObject() as RenderBox?;

    final b = target.currentContext?.findRenderObject() as RenderBox?;

    if (a == null || b == null || !a.hasSize || !b.hasSize) {
      return;
    }

    final start = a.localToGlobal(a.size.center(Offset.zero));

    final end = b.localToGlobal(b.size.center(Offset.zero));

    final url = color.photos.first.toString();

    _flight?.remove();
    _flight?.dispose();

    late final OverlayEntry entry;

    entry = OverlayEntry(
      builder: (_) {
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 720),
          curve: Curves.easeInOutCubic,
          tween: Tween<double>(begin: 0, end: 1),
          onEnd: () {
            if (_flight == entry) {
              entry.remove();
              entry.dispose();
              _flight = null;
            }
          },
          builder: (_, value, child) {
            final position =
                Offset.lerp(start, end, value)! -
                Offset(
                  65 * math.sin(value * math.pi),
                  115 * math.sin(value * math.pi),
                );

            final side = 82 - 64 * value;

            return Positioned(
              left: position.dx - side / 2,
              top: position.dy - side / 2,
              width: side,
              height: side,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: .32 * math.sin(value * math.pi),
                  child: Opacity(opacity: 1 - value * .35, child: child),
                ),
              ),
            );
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x44000000),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Picture(url, radius: 30),
          ),
        );
      },
    );

    _flight = entry;

    overlay.insert(entry);
  }

  Widget _buildGallery(BuildContext c) {
    final photos = color.photos;

    return SizedBox(
      height: MediaQuery.sizeOf(c).width.clamp(260.0, 420.0).toDouble() * .86,
      child: spin
          ? Turntable(p, color, key: ValueKey('studio-${p.id}-${color.id}'))
          : Stack(
              fit: StackFit.expand,
              children: [
                PageView.builder(
                  key: ValueKey('gallery-${p.id}-${color.id}'),
                  itemCount: photos.length,
                  onPageChanged: (value) {
                    setState(() {
                      index = value;
                    });
                  },
                  itemBuilder: (context, i) {
                    return GestureDetector(
                      onTap: () => _openPhoto(i),
                      child: InteractiveViewer(
                        minScale: 1,
                        maxScale: 3,
                        child: Picture(
                          photos[i].toString(),
                          hero: i == 0 ? widget.hero : null,
                          label: p.title,
                          radius: 28,
                        ),
                      ),
                    );
                  },
                ),

                if (p.discountPercent > 0)
                  Positioned(
                    top: 14,
                    left: 14,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF435F),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        '-${p.discountPercent}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),

                Positioned(
                  top: 12,
                  right: 12,
                  child: Material(
                    color: Colors.black.withValues(alpha: .4),
                    shape: const CircleBorder(),
                    child: IconButton(
                      onPressed: () => _openPhoto(index),
                      tooltip: c.tr('Увеличить', 'Үлкейту', 'Zoom'),
                      icon: const Icon(
                        Icons.fullscreen_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  bottom: 14,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .40),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(photos.length, (i) {
                            final active = index == i;

                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: active ? 23 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: active
                                    ? const Color(0xFFBDFF45)
                                    : Colors.white54,
                                borderRadius: BorderRadius.circular(10),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _galleryControls(BuildContext c) {
    final t = c.tr;

    final current = (index + 1).toString().padLeft(2, '0');

    final total = color.photos.length.toString().padLeft(2, '0');

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                spin ? '360°' : '$current / $total',
                key: ValueKey('$spin-$current-$total'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.type.labelLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _toggleStudio,
            style: TextButton.styleFrom(
              foregroundColor: c.palette.accent,
              backgroundColor: c.palette.accent.withValues(alpha: .10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            icon: Icon(
              spin ? Icons.photo_library_outlined : Icons.threesixty_rounded,
              size: 21,
            ),
            label: Text(
              spin ? t('Фото', 'Фото', 'Photos') : '360°',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 6),
          Heart(p.id),
        ],
      ),
    );
  }

  Widget _productInformation(BuildContext c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          p.model,
          style: c.type.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -.8,
            height: 1.12,
          ),
        ),

        const SizedBox(height: 12),

        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              c.money(p.price),
              style: c.type.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
                color: c.palette.accent,
              ),
            ),

            if (p.discountPercent > 0)
              Text(
                c.money(p.originalPrice),
                style: c.type.bodyMedium?.copyWith(
                  decoration: TextDecoration.lineThrough,
                  color: c.palette.ink.withValues(alpha: .55),
                ),
              ),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFB800).withValues(alpha: .13),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: Color(0xFFFFB800),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    p.rating.mean.toStringAsFixed(1),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (p.tag == Label.limited) sm,
        if (p.tag == Label.limited) const Countdown(),
      ],
    );
  }

  Widget _colorSelector(BuildContext c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          c.tr('Цвет', 'Түс', 'Color'),
          style: c.type.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),

        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final variant in p.variants)
              ChoiceChip(
                showCheckmark: false,
                avatar: CircleAvatar(
                  backgroundColor: Color(variant.tone.argb),
                  radius: 10,
                ),
                label: Text(variant.name, overflow: TextOverflow.ellipsis),
                selected: variant.id == color.id,
                selectedColor: c.palette.accent.withValues(alpha: .18),
                side: BorderSide(
                  color: variant.id == color.id
                      ? c.palette.accent
                      : c.palette.line,
                  width: 1.3,
                ),
                onSelected: (_) => _selectColor(variant),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _findSize() async {
    final selectedSize = await showDialog<int>(
      context: context,
      builder: (_) => Fit(color),
    );

    if (selectedSize != null && mounted) {
      setState(() {
        size = selectedSize;
        added = false;
      });
    }
  }

  Widget _sizeSelector(BuildContext c) {
    final t = c.tr;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'EU',
              style: c.type.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Flexible(
              flex: 5,
              child: TextButton.icon(
                onPressed: _findSize,
                icon: const Icon(Icons.straighten_rounded, size: 20),
                label: Text(
                  t('Подбор размера', 'Өлшем таңдау', 'Size finder'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 5),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entry in color.stock.entries)
              ChoiceChip(
                showCheckmark: false,
                selected: size == entry.key,
                selectedColor: c.palette.accent,
                disabledColor: c.palette.panel.withValues(alpha: .35),
                side: BorderSide(
                  color: size == entry.key ? c.palette.accent : c.palette.line,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 10,
                ),
                label: Text(
                  '${entry.key}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: size == entry.key
                        ? ThemeData.estimateBrightnessForColor(
                                    c.palette.accent,
                                  ) ==
                                  Brightness.dark
                              ? Colors.white
                              : Colors.black
                        : entry.value == 0
                        ? c.palette.ink.withValues(alpha: .35)
                        : c.palette.ink,
                    decoration: entry.value == 0
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                onSelected: entry.value == 0
                    ? null
                    : (_) {
                        setState(() {
                          size = entry.key;
                          added = false;
                        });
                      },
              ),
          ],
        ),

        const SizedBox(height: 10),

        AnimatedSwitcher(
          duration: const Duration(milliseconds: 230),
          child: size == null
              ? const SizedBox.shrink()
              : Row(
                  key: ValueKey(size),
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 17,
                      color: Color(0xFF52D69B),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${t("Осталось", "Қалды", "In stock")} · ${color.stock[size]}',
                        style: c.type.bodySmall?.copyWith(
                          color: const Color(0xFF52D69B),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _description(BuildContext c) {
    return Glass(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: c.palette.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  c.tr('Описание', 'Сипаттама', 'Description'),
                  style: c.type.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(p.description, style: c.type.bodyMedium?.copyWith(height: 1.55)),
        ],
      ),
    );
  }

  Widget _comparisonButton(BuildContext c, bool selected) {
    final t = c.tr;

    return OutlinedButton.icon(
      icon: Icon(selected ? Icons.check_circle_rounded : Icons.balance_rounded),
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
        textAlign: TextAlign.center,
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final state = c.watch<ShopCubit>().state;
    final t = c.tr;

    final selected = state.compare.contains(p.id);

    final similar = state.products.where(
      (item) =>
          item.id != p.id &&
          (item.brand == p.brand || item.category == p.category),
    );

    return Screen(
      p.brand,
      ListView(
        padding: pad,
        children: [
          _buildGallery(c),

          _galleryControls(c),

          _productInformation(c),

          gap,

          _colorSelector(c),

          gap,

          _sizeSelector(c),

          gap,

          _description(c),

          gap,

          _comparisonButton(c, selected),

          gap,

          Shelf(
            t('Похожие модели', 'Ұқсас үлгілер', 'You may also like'),
            'near-${p.id}',
            similar,
          ),

          Ratings(p),

          const SizedBox(height: 20),
        ],
      ),
      actions: [
        if (!c.canPop())
          IconButton(
            onPressed: () => c.go('/'),
            icon: const Icon(Icons.home_outlined),
          ),

        BagIcon(target: target),
      ],
      bottom: Container(
        key: source,
        child: ActionButton(
          added
              ? t(
                  'Добавлено в корзину ✓',
                  'Себетке қосылды ✓',
                  'Added to bag ✓',
                )
              : '${t("В корзину", "Себетке", "Add to bag")} · ${c.money(p.price)}',
          add,
          icon: added ? Icons.check_circle_rounded : Icons.add_shopping_cart,
        ),
      ),
    );
  }
}
