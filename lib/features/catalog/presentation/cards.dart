import 'dart:async';
import '../../../core/presentation/ui.dart';

void details(BuildContext c, Sneaker p, {String? tag, String? variant}) {
  c.push(
    Uri(
      path: '/shoe/${p.id}',
      queryParameters: {
        if (tag != null) 'hero': tag,
        if (variant != null) 'color': variant,
      },
    ).toString(),
  );
}

class ProductCard extends StatelessWidget {
  final Sneaker product;
  final String section;
  final bool row;
  final Colorway? color;
  const ProductCard(
    this.product,
    this.section, {
    this.row = false,
    this.color,
    super.key,
  });
  @override
  Widget build(BuildContext c) {
    final p = product, v = color ?? p.variants.first;
    final tag = '$section-${p.id}';
    final active = c.select<ShopCubit, bool>(
      (b) => b.state.compare.contains(p.id),
    );
    final area = Stack(
      fit: StackFit.expand,
      children: [
        Picture(v.photos.first.toString(), hero: tag, label: p.title),
        Positioned(right: 0, top: 0, child: Heart(p.id)),
        Positioned(
          left: 6,
          bottom: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xee171827),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              child: Text(
                p.discountPercent > 0 ? '−${p.discountPercent}%' : p.tag.title,
                style: c.type.labelSmall!.copyWith(
                  color: Colors.white,
                  letterSpacing: .3,
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final info = Padding(
      padding: const EdgeInsets.fromLTRB(10, 7, 6, 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${p.brand}  ·  ★ ${p.rating.mean.toStringAsFixed(1)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: c.type.bodySmall!.copyWith(color: c.palette.muted),
          ),
          Text(
            p.model,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: c.type.titleMedium,
          ),
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(c.money(p.price), style: c.type.labelLarge),
                ),
              ),
              IconButton(
                tooltip: c.tr('Сравнение', 'Салыстыру', 'Compare'),
                onPressed: () {
                  c.shop.toggle('compare', p.id);
                  if (!active)
                    c.say(
                      c.tr('В сравнении', 'Салыстыруда', 'Comparing') +
                          ' · ${c.s.compare.length}/2',
                    );
                },
                icon: Icon(
                  active ? Icons.check_circle : Icons.balance,
                  size: 19,
                  color: active ? c.palette.accent : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return Material(
      color: c.palette.panel,
      borderRadius: BorderRadius.circular(21),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => details(c, p, tag: tag, variant: v.id),
        child: row
            ? Row(
                children: [
                  SizedBox(
                    width: 118,
                    child: Center(
                      child: AspectRatio(aspectRatio: 1, child: area),
                    ),
                  ),
                  Expanded(child: info),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: area),
                  info,
                ],
              ),
      ),
    );
  }
}

double cardHeight(BuildContext c) =>
    270 + 110 * (MediaQuery.textScalerOf(c).scale(14) / 14 - 1).clamp(0, 3);

class Shelf extends StatelessWidget {
  final String title, section;
  final Iterable<Sneaker> items;
  final String? route;
  const Shelf(this.title, this.section, this.items, {this.route, super.key});
  @override
  Widget build(BuildContext c) {
    final list = items.take(8).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        BlockTitle(title, more: route == null ? null : () => c.go(route!)),
        SizedBox(
          height: cardHeight(c),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, i) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(
              width: 182,
              child: ProductCard(list[i], section),
            ).animate(delay: (i * 50).ms).fadeIn().slideX(begin: .08, end: 0),
          ),
        ),
      ],
    );
  }
}

class SearchBox extends StatefulWidget {
  final ValueChanged<String> changed;
  final String initial;
  const SearchBox(this.changed, {this.initial = '', super.key});
  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  Timer? pending;
  void changed(String value) {
    pending?.cancel();
    widget.changed(value);
  }

  void schedule(String value) {
    pending?.cancel();
    if (value.isEmpty) {
      changed(value);
      return;
    }
    pending = Timer(const Duration(milliseconds: 350), () => changed(value));
  }

  @override
  void dispose() {
    pending?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Autocomplete<Sneaker>(
    initialValue: TextEditingValue(text: widget.initial),
    displayStringForOption: (p) => p.title,
    optionsBuilder: (v) => v.text.trim().isEmpty
        ? const <Sneaker>[]
        : c.s.products
              .where(
                (p) =>
                    p.title.toLowerCase().contains(v.text.trim().toLowerCase()),
              )
              .take(5),
    onSelected: (p) {
      FocusScope.of(c).unfocus();
      changed(p.title);
      details(c, p);
    },
    fieldViewBuilder: (context, controller, node, submit) => TextField(
      controller: controller,
      focusNode: node,
      onChanged: schedule,
      onSubmitted: (_) => node.unfocus(),
      decoration: InputDecoration(
        hintText: c.tr(
          'Поиск по модели или бренду',
          'Бренд немесе модель',
          'Model or brand',
        ),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          onPressed: () {
            controller.clear();
            changed('');
            node.unfocus();
          },
          icon: const Icon(Icons.close, size: 18),
        ),
      ),
    ),
  );
}

class Countdown extends StatelessWidget {
  const Countdown({super.key});
  @override
  Widget build(BuildContext c) => StreamBuilder(
    stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
    builder: (c, _) {
      final d = c.s.release.difference(DateTime.now());
      String pad(int n) => n.toString().padLeft(2, '0');
      return Text(
        d.isNegative
            ? c.tr('Релиз открыт', 'Сатылымда', 'Available now')
            : '${pad(d.inHours)}:${pad(d.inMinutes % 60)}:${pad(d.inSeconds % 60)}',
        style: c.type.titleMedium!.copyWith(
          color: c.palette.accent,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    },
  );
}
