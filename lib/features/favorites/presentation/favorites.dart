import '../../../core/presentation/ui.dart';
import '../../catalog/presentation/catalog.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state;
    final list = s.products.where((p) => s.likes.contains(p.id)).toList();
    return Screen(
      c.tr('Избранное', 'Таңдаулылар', 'Favorites'),
      list.isEmpty
          ? Empty(
              c.tr(
                'Выберите первую пару',
                'Алғашқы жұбыңызды таңдаңыз',
                'Pick your first pair',
              ),
              icon: Icons.favorite_outline,
              tap: () => c.go('/catalog'),
            )
          : CustomScrollView(slivers: [ItemsGrid(list, 'likes')]),
      back: false,
      actions: [const BagIcon()],
    );
  }
}
