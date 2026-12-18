import 'feed.dart';
import 'dart:async';
import '../../../core/presentation/ui.dart';
import '../domain/catalog.dart';
import 'cards.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String query = '', brand = '';
  final slider = PageController();
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (slider.hasClients &&
          mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          !MediaQuery.disableAnimationsOf(context) &&
          !slider.position.isScrollingNotifier.value) {
        slider.animateToPage(
          ((slider.page ?? 0).round() + 1) % 3,
          duration: 650.ms,
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    slider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state;
    if (s.products.isEmpty) return const SizedBox();
    final all = s.products;
    final list = all
        .where(
          (p) =>
              (brand.isEmpty || p.brand == brand) &&
              p.title.toLowerCase().contains(query.trim().toLowerCase()),
        )
        .toList();
    final drops = all.where((p) => p.tag == Label.limited).take(3).toList();
    final t = c.tr;
    return Screen(
      'SoleVault',
      CustomScrollView(
        key: const PageStorageKey('home'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${t("Привет", "Сәлем", "Hey")}, ${s.name.split(" ").first}!',
                    style: c.type.headlineMedium,
                  ),
                  gap,
                  SearchBox((q) => setState(() => query = q)),
                  sm,
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final b in [
                          '',
                          ...all.map((p) => p.brand).toSet(),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                b.isEmpty ? t('Все', 'Бәрі', 'All') : b,
                              ),
                              selected: brand == b,
                              onSelected: (_) => setState(() => brand = b),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (brand.isEmpty && query.isEmpty) ...[
                    gap,
                    SizedBox(
                      height: 246,
                      child: PageView.builder(
                        controller: slider,
                        itemCount: drops.length,
                        itemBuilder: (c, i) {
                          final p = drops[i];
                          return GestureDetector(
                            onTap: () => details(c, p),
                            child: Glass(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        FittedBox(
                                          child: Text(
                                            'NEW DROP',
                                            style: c.type.labelSmall!.copyWith(
                                              color: c.palette.accent,
                                            ),
                                          ),
                                        ),
                                        sm,
                                        Flexible(
                                          child: Text(
                                            p.model,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: c.type.titleLarge,
                                          ),
                                        ),
                                        sm,
                                        const FittedBox(child: Countdown()),
                                        sm,
                                        Text(
                                          '0${i + 1}   /   03  ↗',
                                          style: c.type.labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    flex: 6,
                                    child: AnimatedBuilder(
                                      animation: slider,
                                      builder: (c, child) {
                                        final d =
                                            slider.hasClients &&
                                                slider
                                                    .position
                                                    .hasContentDimensions
                                            ? (slider.page ?? 0) - i
                                            : 0;
                                        return Transform.translate(
                                          offset: Offset(d * 50, 0),
                                          child: Transform.rotate(
                                            angle: -.12 + d * .16,
                                            child: child,
                                          ),
                                        );
                                      },
                                      child:
                                          AspectRatio(
                                                aspectRatio: .91,
                                                child: Picture(
                                                  p.variants.first.photos[1]
                                                      .toString(),
                                                  radius: 24,
                                                ),
                                              )
                                              .animate(
                                                onPlay: (a) {
                                                  if (!MediaQuery.disableAnimationsOf(
                                                    c,
                                                  )) {
                                                    a.repeat(reverse: true);
                                                  }
                                                },
                                              )
                                              .moveY(
                                                begin: -5,
                                                end: 5,
                                                duration: 2600.ms,
                                                curve: Curves.easeInOut,
                                              ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    gap,
                    ActionButton(
                      'Sneaker Match',
                      () => c.push('/match'),
                      icon: Icons.style_outlined,
                    ),
                    sm,
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => c.push('/daily'),
                            icon: const Icon(Icons.casino_outlined),
                            label: Text(
                              t('Приз дня', 'Күн сыйы', 'Daily spin'),
                            ),
                          ),
                        ),
                        sm,
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => c.push('/compare'),
                            icon: const Icon(Icons.balance),
                            label: Text(t('Сравнить', 'Салыстыру', 'Compare')),
                          ),
                        ),
                      ],
                    ),
                    Shelf(
                      t('Трендовое', 'Трендте', 'Trending'),
                      'hot',
                      all.where((p) => p.tag == Label.hot),
                      route: '/catalog?filter=hot',
                    ),
                    Shelf(
                      t('Скидки', 'Жеңілдіктер', 'On sale'),
                      'deals',
                      all.where((p) => p.discountPercent > 0),
                      route: '/catalog?filter=sale',
                    ),
                    Shelf(
                      t('Для бега', 'Жүгіруге', 'Running'),
                      'run',
                      all.where((p) => p.category == Category.running),
                      route: '/catalog?filter=run',
                    ),
                  ],
                  BlockTitle(
                    '${t('Все модели', 'Барлық модельдер', 'All pairs')} · ${list.length}',
                  ),
                ],
              ),
            ),
          ),
          if (list.isEmpty)
            SliverToBoxAdapter(
              child: Empty(
                t('Нет совпадений', 'Табылмады', 'No matches'),
                icon: Icons.search_off,
              ),
            )
          else
            ItemsGrid(list, 'home', loop: brand.isEmpty && query.isEmpty),
        ],
      ),
      back: false,
      actions: [
        IconButton(
          onPressed: () => c.push('/notifications'),
          icon: Badge(
            isLabelVisible: s.notices.length > (s.data['read'] ?? 0),
            child: const Icon(Icons.notifications_none),
          ),
        ),
        const BagIcon(),
      ],
    );
  }
}

class ItemsGrid extends StatelessWidget {
  final List<Sneaker> items;
  final String section;
  final bool row, loop;
  final CatalogQuery query;
  const ItemsGrid(
    this.items,
    this.section, {
    this.row = false,
    this.loop = false,
    this.query = const CatalogQuery(),
    super.key,
  });
  @override
  Widget build(BuildContext c) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
    sliver: SliverLayoutBuilder(
      builder: (c, box) {
        final cols = row ? 1 : (box.crossAxisExtent / 158).floor().clamp(1, 4);
        return SliverGrid.builder(
          itemCount: loop ? null : items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 10,
            mainAxisSpacing: 12,
            mainAxisExtent: cardHeight(c) - (row ? 125 : 0),
          ),
          itemBuilder: (c, i) {
            final cycle = i ~/ items.length;
            final p = items[(i + cycle * 7) % items.length];
            final color = p.variants
                .where(
                  (v) =>
                      (query.tones.isEmpty || query.tones.contains(v.tone)) &&
                      (query.sizes.isEmpty || query.sizes.any(v.available)),
                )
                .firstOrNull;
            return ProductCard(
                  p,
                  "$section-$cycle",
                  row: row,
                  color: color,
                  key: ValueKey((p.id, cycle)),
                )
                .animate(delay: (i % 4 * 45).ms)
                .fadeIn(duration: 260.ms)
                .slideY(begin: .06, end: 0);
          },
        );
      },
    ),
  );
}

class Catalog extends StatefulWidget {
  final String filter;
  const Catalog(this.filter, {super.key});
  @override
  State<Catalog> createState() => _CatalogState();
}

class _CatalogState extends State<Catalog> {
  late CatalogQuery q = CatalogQuery(
    categories: widget.filter == 'run' ? {Category.running} : {},
    onlySale: widget.filter == 'sale',
  );
  late bool hot = widget.filter == 'hot';
  String search = '';
  SortOrder order = SortOrder.featured;
  bool row = false;
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state, t = c.tr;
    final list = s.products
        .where(
          (p) =>
              q.matches(p) &&
              (!hot || p.tag == Label.hot) &&
              p.title.toLowerCase().contains(search.toLowerCase().trim()),
        )
        .toList();
    if (order == SortOrder.featured) {
      final online = list.where((p) => p.id.startsWith('dj')).toList();
      list.removeWhere((p) => p.id.startsWith('dj'));
      list.insertAll(0, online);
    }
    switch (order) {
      case SortOrder.lowPrice:
        list.sort((a, b) => a.price.compareTo(b.price));
      case SortOrder.highPrice:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SortOrder.topRated:
        list.sort((a, b) => b.rating.mean.compareTo(a.rating.mean));
      default:
        break;
    }
    return Screen(
      t('Каталог', 'Каталог', 'Catalog'),
      CustomScrollView(
        key: PageStorageKey('catalog-${widget.filter}'),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  const FeedStatus(),
                  SearchBox((v) => setState(() => search = v)),
                  sm,
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.tune),
                        onPressed: () async {
                          final result =
                              await showModalBottomSheet<CatalogQuery>(
                                context: c,
                                isScrollControlled: true,
                                useSafeArea: true,
                                builder: (_) => Filters(q),
                              );
                          if (result != null && mounted) {
                            setState(() => q = result);
                          }
                        },
                        label: Text(
                          '${t('Фильтры', 'Сүзгілер', 'Filters')} · ${list.length}',
                        ),
                      ),
                      PopupMenuButton<SortOrder>(
                        icon: const Icon(Icons.sort),
                        initialValue: order,
                        onSelected: (v) => setState(() => order = v),
                        itemBuilder: (_) => [
                          for (final v in SortOrder.values)
                            PopupMenuItem(
                              value: v,
                              child: Text(
                                [
                                  t('Популярные', 'Танымал', 'Popular'),
                                  t('Дешевле', 'Арзан', 'Price ↑'),
                                  t('Дороже', 'Қымбат', 'Price ↓'),
                                  t('Рейтинг', 'Баға', 'Rating'),
                                ][v.index],
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => setState(() => row = !row),
                        icon: Icon(row ? Icons.grid_view : Icons.view_list),
                      ),
                      if (hot)
                        InputChip(
                          label: const Text('Hot'),
                          onDeleted: () => setState(() => hot = false),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Empty(
                t('Ничего не найдено', 'Табылмады', 'No results'),
                caption: t(
                  'Попробуйте изменить фильтры',
                  'Сүзгіні өзгертіңіз',
                  'Try different filters',
                ),
                icon: Icons.filter_alt_off_outlined,
              ),
            )
          else
            ItemsGrid(list, 'catalog', row: row, query: q),
        ],
      ),
      back: false,
      actions: [
        IconButton(
          onPressed: () => c.push('/compare'),
          icon: Badge.count(
            count: s.compare.length,
            isLabelVisible: s.compare.isNotEmpty,
            child: const Icon(Icons.balance),
          ),
        ),
        const BagIcon(),
      ],
    );
  }
}

class Filters extends StatefulWidget {
  final CatalogQuery initial;
  const Filters(this.initial, {super.key});
  @override
  State<Filters> createState() => _FiltersState();
}

class _FiltersState extends State<Filters> {
  late final brands = widget.initial.brands.toSet(),
      colors = widget.initial.tones.toSet(),
      sizes = widget.initial.sizes.toSet(),
      categories = widget.initial.categories.toSet();
  late bool sale = widget.initial.onlySale;
  late RangeValues range = RangeValues(
    widget.initial.minPrice.toDouble(),
    widget.initial.maxPrice.clamp(0, 200000).toDouble(),
  );
  Widget options<T>(Iterable<T> all, Set<T> chosen, String Function(T) label) =>
      Wrap(
        spacing: 6,
        children: [
          for (final v in all)
            FilterChip(
              label: Text(label(v)),
              avatar: v is Tone
                  ? CircleAvatar(backgroundColor: Color(v.argb))
                  : null,
              selected: chosen.contains(v),
              onSelected: (on) => setState(() {
                if (on) {
                  chosen.add(v);
                } else {
                  chosen.remove(v);
                }
              }),
            ),
        ],
      );
  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    final query = CatalogQuery(
      brands: brands,
      tones: colors,
      categories: categories,
      sizes: sizes,
      minPrice: range.start.round(),
      maxPrice: range.end.round(),
      onlySale: sale,
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t('Фильтры', 'Сүзгілер', 'Filters'),
              style: c.type.headlineMedium,
            ),
            BlockTitle(t('Бренд', 'Бренд', 'Brand')),
            options(c.s.products.map((p) => p.brand).toSet(), brands, (v) => v),
            BlockTitle(
              '${c.money(query.minPrice)} – ${c.money(query.maxPrice)}',
            ),
            RangeSlider(
              values: range,
              min: 0,
              max: 200000,
              divisions: 200,
              onChanged: (v) => setState(() => range = v),
            ),
            options(Category.values, categories, (v) => v.name.toUpperCase()),
            BlockTitle(t('Размер EU', 'Өлшем EU', 'EU size')),
            options(List.generate(11, (i) => i + 36), sizes, (v) => '$v'),
            BlockTitle(t('Цвет', 'Түс', 'Color')),
            options(
              Tone.values,
              colors,
              (v) => t(
                [
                  'Чёрный',
                  'Белый',
                  'Серый',
                  'Кремовый',
                  'Зелёный',
                  'Синий',
                  'Оранжевый',
                  'Красный',
                  'Коричневый',
                  'Жёлтый',
                  'Розовый',
                  'Фиолетовый',
                  'Золотой',
                ][v.index],
                [
                  'Қара',
                  'Ақ',
                  'Сұр',
                  'Крем',
                  'Жасыл',
                  'Көк',
                  'Қызғылт сары',
                  'Қызыл',
                  'Қоңыр',
                  'Сары',
                  'Қызғылт',
                  'Күлгін',
                  'Алтын',
                ][v.index],
                v.name,
              ),
            ),
            SwitchListTile(
              value: sale,
              onChanged: (v) => setState(() => sale = v),
              title: Text(
                t('Только со скидкой', 'Тек жеңілдікпен', 'Only sale'),
              ),
            ),
            ActionButton(
              '${t("Показать", "Көрсету", "Show")} · ${c.s.products.where(query.matches).length}',
              () => Navigator.pop(c, query),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, const CatalogQuery()),
              child: Text(t('Сбросить', 'Тазалау', 'Reset')),
            ),
          ],
        ),
      ),
    );
  }
}
