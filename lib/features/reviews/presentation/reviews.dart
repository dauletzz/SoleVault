import 'dart:convert';
import '../../../core/presentation/ui.dart';
import '../data/feedback_source.dart';

class ReviewCard extends StatelessWidget {
  final Data item;
  const ReviewCard(this.item, {super.key});
  @override
  Widget build(BuildContext c) {
    final liked = c.select<ShopCubit, bool>(
      (b) => b.state.ids('votes').contains(item['id']),
    );
    final String name = item['name'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Glass(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(child: Text(name.characters.first)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.type.titleMedium,
                  ),
                ),
                Text(
                  dateText(DateTime.parse(item['at'])),
                  style: c.type.bodySmall,
                ),
              ],
            ),
            sm,
            Text(
              '★' * (item['stars'] as int),
              style: TextStyle(color: c.palette.accent),
            ),
            sm,
            Text(item['text']),
            sm,
            if (item['image'] != null || item['photo'] != null)
              SizedBox(
                height: 104,
                width: 120,
                child: item['photo'] != null
                    ? Image.memory(
                        base64Decode(item['photo']),
                        fit: BoxFit.cover,
                      )
                    : Picture(item['image']),
              ),
            TextButton.icon(
              onPressed: () => c.shop.toggle('votes', item['id']),
              icon: Icon(
                liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 17,
              ),
              label: Text(
                '${c.tr("Полезно", "Пайдалы", "Helpful")} · ${(item["votes"] ?? 0) + (liked ? 1 : 0)}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Ratings extends StatefulWidget {
  final Sneaker product;
  const Ratings(this.product, {super.key});
  @override
  State<Ratings> createState() => _RatingsState();
}

class _RatingsState extends State<Ratings> {
  int filter = 0, sort = 0, count = 3;
  @override
  Widget build(BuildContext c) {
    final p = widget.product, s = c.watch<ShopCubit>().state, t = c.tr;
    final list = FeedbackSource.forProduct(p, s);
    final rating = Rating([
      for (int i = 1; i <= 5; i++) list.where((e) => e['stars'] == i).length,
    ]);
    final rows = list
        .where((e) => filter == 0 || e['stars'] == filter)
        .toList();
    final key = ['at', 'stars', 'votes'][sort];
    rows.sort((a, b) => (b[key] ?? 0).compareTo(a[key] ?? 0));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlockTitle('${t("Отзывы", "Пікірлер", "Reviews")} · ${rating.total}'),
        Glass(
          child: Row(
            children: [
              Text(
                '${rating.mean.toStringAsFixed(1)} ★',
                style: c.type.headlineMedium,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (int i = 5; i > 0; i--)
                      Row(
                        children: [
                          Text('$i   '),
                          Expanded(
                            child: LinearProgressIndicator(
                              value: rating.counts[i - 1] / rating.total,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          SizedBox(
                            width: 38,
                            child: Text(
                              '${rating.counts[i - 1]}',
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!s.reviewed(p.id))
          TextButton.icon(
            onPressed: s.purchased(p.id)
                ? () => showModalBottomSheet(
                    context: c,
                    useSafeArea: true,
                    isScrollControlled: true,
                    builder: (_) => WriteReview(p),
                  )
                : null,
            icon: const Icon(Icons.rate_review_outlined),
            label: Text(
              s.purchased(p.id)
                  ? t('Написать отзыв', 'Пікір жазу', 'Write a review')
                  : t(
                      'Отзыв доступен после покупки',
                      'Сатып алғаннан кейін',
                      'Review after purchase',
                    ),
            ),
          ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            DropdownButton<int>(
              value: filter,
              items: [
                for (int i = 0; i <= 5; i++)
                  DropdownMenuItem(
                    value: i,
                    child: Text(i == 0 ? t('Все', 'Бәрі', 'All') : '$i ★'),
                  ),
              ],
              onChanged: (n) => setState(() {
                filter = n!;
                count = 3;
              }),
            ),
            DropdownButton<int>(
              value: sort,
              items: [
                for (final (i, label) in [
                  t('Сначала новые', 'Жаңалары', 'Recent'),
                  t('По оценке', 'Бағасы', 'Rating'),
                  t('Полезные', 'Пайдалы', 'Helpful'),
                ].indexed)
                  DropdownMenuItem(value: i, child: Text(label)),
              ],
              onChanged: (n) => setState(() => sort = n!),
            ),
          ],
        ),
        if (rows.isEmpty)
          Text(
            t(
              'Нет отзывов с такой оценкой',
              'Пікір жоқ',
              'No matching reviews',
            ),
          ),
        for (final row in rows.take(count))
          ReviewCard(row, key: ValueKey(row['id'])),
        if (rows.length > count)
          OutlinedButton(
            onPressed: () => setState(() => count += 6),
            child: Text(t('Показать ещё', 'Тағы көрсету', 'Load more')),
          ),
      ],
    );
  }
}

class WriteReview extends StatefulWidget {
  final Sneaker shoe;
  const WriteReview(this.shoe, {super.key});
  @override
  State<WriteReview> createState() => _WriteReviewState();
}

class _WriteReviewState extends State<WriteReview> {
  String text = '';
  String? photo;
  int stars = 5;
  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    return SingleChildScrollView(
      padding: pad.add(
        EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.shoe.title, style: c.type.titleLarge),
          Wrap(
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => stars = i),
                  icon: Icon(
                    i <= stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: c.palette.accent,
                  ),
                ),
            ],
          ),
          TextField(
            maxLines: 4,
            maxLength: 800,
            decoration: InputDecoration(
              hintText: t('Как сидит пара?', 'Қалай отыр?', 'How is the fit?'),
            ),
            onChanged: (v) => setState(() => text = v),
          ),
          TextButton.icon(
            onPressed: () async {
              if (photo != null) {
                setState(() => photo = null);
                return;
              }
              final v = await pick(c);
              if (mounted) setState(() => photo = v);
            },
            icon: const Icon(Icons.image_outlined),
            label: Text(
              photo == null
                  ? t('Добавить фото', 'Фото қосу', 'Add photo')
                  : t('Удалить фото', 'Өшіру', 'Remove photo'),
            ),
          ),
          ActionButton(
            t('Опубликовать', 'Жариялау', 'Post'),
            text.trim().length < 5
                ? null
                : () {
                    if (c.shop.review(widget.shoe, stars, text, photo)) {
                      Navigator.pop(c);
                    }
                  },
          ),
        ],
      ),
    );
  }
}
