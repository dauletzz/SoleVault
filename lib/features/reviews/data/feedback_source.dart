import '../../../core/data/vault.dart';
import '../../product/domain/sneaker.dart';
import '../../profile/presentation/shop_cubit.dart';

class FeedbackSource {
  static List<Data> forProduct(Sneaker p, ShopState s) {
    final all = <Data>[...s.reviews.where((v) => v['product'] == p.id)];
    const names = [
      'Алия',
      'Мади',
      'София',
      'Дамир',
      'Зере',
      'Арман',
      'Елена',
      'Тимур',
      'Анна',
      'Аружан',
      'Мирас',
      'Алексей',
    ];
    const notes = [
      [
        'Размер оказался мал, пришлось вернуть.',
        'В пятке тесно, мне не подошли.',
      ],
      [
        'Долго разнашивал, посадка узкая.',
        'Оттенок вживую темнее. Колодка жёсткая.',
      ],
      [
        'Красивые, но шнурки короткие.',
        'Для прогулок нормально, для зала выберу другую модель.',
      ],
      [
        'Мягкие, только посадка чуть плотнее обычного.',
        'Приятные материалы, хотелось бы ещё одну пару шнурков.',
      ],
      [
        'Ношу каждый день. Стопа не устаёт даже к вечеру.',
        'Размер совпал, цвет как на фото.',
        'Удобно сидят с первого дня. Очень нравится силуэт.',
        'Аккуратная строчка, пятка хорошо держится.',
      ],
    ];
    final seed = int.parse(p.id.substring(2));
    int n = 0;
    for (final (i, count) in p.rating.counts.indexed) {
      for (int j = 0; j < count; j++) {
        final k = seed + 37 * n++;
        final v = p.variants[k % p.variants.length];
        all.add({
          'id': '${p.id}-$n',
          'product': p.id,
          'name':
              '${names[k % names.length]} ${String.fromCharCode(1040 + k % 28)}.',
          'stars': i + 1,
          'text': '${notes[i][k % notes[i].length]} · ${v.name}',
          'at': DateTime.now()
              .subtract(Duration(days: 1 + k % 350))
              .toIso8601String(),
          'image': n % 4 == 0 ? v.photos[k % 3].toString() : null,
          'votes': k % 37,
        });
      }
    }
    return all;
  }
}
