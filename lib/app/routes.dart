import '../features/catalog/presentation/feed.dart';
import '../core/presentation/ui.dart';
import '../features/auth/presentation/entry.dart';
import '../features/auth/presentation/gate.dart';
import '../features/catalog/presentation/catalog.dart';
import '../features/checkout/presentation/checkout.dart';
import '../features/cart/presentation/bag_page.dart';
import '../features/favorites/presentation/favorites.dart';
import '../features/product/presentation/detail.dart';
import '../features/profile/presentation/profile.dart';
import '../features/discovery/presentation/club.dart';

class ProductRedirect {
  String? _pending;
  String? resolve(Gate gate, Uri uri) {
    final path = uri.path;
    if (path.startsWith('/product/')) {
      final validOrigin = uri.hasScheme
          ? uri.scheme == 'narxoz' && uri.host == 'store'
          : !uri.hasAuthority;
      final match = RegExp(
        r'^/product/((?:sv|dj)[0-9]{1,12})$',
      ).firstMatch(path);
      _pending = validOrigin && match != null ? '/shoe/${match[1]}' : '/';
    }
    if (gate == Gate.member && _pending != null) {
      final target = _pending;
      _pending = null;
      return target == path ? null : target;
    }
    return guard(gate, path);
  }
}

GoRouter routes(GateCubit auth) {
  final links = ProductRedirect();
  GoRoute route(
    String path,
    Widget Function(BuildContext, GoRouterState) builder, {
    bool private = true,
  }) => GoRoute(
    path: path,
    pageBuilder: (c, s) => CustomTransitionPage<void>(
      key: s.pageKey,
      transitionDuration: const Duration(milliseconds: 330),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      transitionsBuilder: (c, animation, secondary, child) {
        if (MediaQuery.disableAnimationsOf(c)) return child;
        final curve = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(.045, .012),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          ),
        );
      },
      child: private
          ? BlocBuilder<ShopCubit, ShopState>(
              buildWhen: (a, b) => a.user.id != b.user.id,
              builder: (ctx, state) => state.user.id.isEmpty
                  ? const SizedBox.shrink()
                  : builder(ctx, s),
            )
          : builder(c, s),
    ),
  );
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth.refresh,
    redirect: (_, s) => links.resolve(auth.state, s.uri),
    onException: (c, s, r) => r.go('/'),
    routes: [
      GoRoute(path: '/product/:id', redirect: (_, s) => '/'),
      route('/splash', (_, s) => const Launch(), private: false),
      route('/intro', (_, s) => const Intro(), private: false),
      for (final name in ['login', 'register', 'reset'])
        route(
          '/$name',
          (_, s) => AuthPage(name, key: ValueKey(name)),
          private: false,
        ),
      ShellRoute(
        builder: (c, s, child) => _Tabs(s.uri.path, child),
        routes: [
          route('/', (_, s) => const Home()),
          route(
            '/catalog',
            (_, s) => FeedGate(
              child: Catalog(
                s.uri.queryParameters['filter'] ?? '',
                key: ValueKey(s.uri.toString()),
              ),
            ),
          ),
          route('/favorites', (_, s) => const FavoritesPage()),
          route('/bag', (_, s) => const BagPage()),
          route('/profile', (_, s) => const ProfilePage()),
        ],
      ),
      route('/shoe/:id', (c, s) {
        final p = c.s.products
            .where((v) => v.id == s.pathParameters['id'])
            .firstOrNull;
        if (p == null) {
          return Screen(
            'SoleVault',
            Empty(
              c.tr('Модель недоступна', 'Модель жоқ', 'Unavailable'),
              tap: () => c.go('/catalog'),
            ),
          );
        }
        return Detail(
          p,
          hero: s.uri.queryParameters['hero'],
          variant: s.uri.queryParameters['color'],
        );
      }),
      route(
        '/checkout',
        (c, s) => c.s.lines.isEmpty ? const BagPage() : const Checkout(),
      ),
      route('/match', (_, s) => const MatchPage()),
      route('/daily', (_, s) => const Daily()),
      route('/compare', (_, s) => const ComparePage()),
      route('/order/:id', (_, s) => OrderView(s.pathParameters['id']!)),
      route(
        '/success/:id',
        (_, s) => OrderView(s.pathParameters['id']!, success: true),
      ),
      for (final name in [
        'orders',
        'cards',
        'addresses',
        'reviews',
        'notifications',
        'settings',
        'help',
      ])
        route('/$name', (_, s) => ProfileSection(name, key: ValueKey(name))),
    ],
  );
}

class _Tabs extends StatelessWidget {
  final String path;
  final Widget child;
  const _Tabs(this.path, this.child);
  @override
  Widget build(BuildContext c) {
    final s = c.watch<ShopCubit>().state;
    if (s.user.id.isEmpty) return const SizedBox.shrink();
    final t = c.tr;
    final entries = [
      ('/', Icons.home_outlined, t('Главная', 'Басты', 'Home')),
      (
        '/catalog',
        Icons.grid_view_outlined,
        t('Каталог', 'Каталог', 'Catalog'),
      ),
      (
        '/favorites',
        Icons.favorite_border,
        t('Избранное', 'Таңдаулы', 'Favorites'),
      ),
      ('/bag', Icons.shopping_bag_outlined, t('Корзина', 'Себет', 'Bag')),
      ('/profile', Icons.person_outline, t('Профиль', 'Профиль', 'Profile')),
    ];
    final index = entries.indexWhere((e) => e.$1 == path);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        height: 68,
        backgroundColor: c.palette.base,
        indicatorColor: c.palette.accent.withValues(alpha: .24),
        selectedIndex: index < 0 ? 0 : index,
        onDestinationSelected: (i) => c.go(entries[i].$1),
        labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
        destinations: [
          for (final (i, e) in entries.indexed)
            NavigationDestination(
              icon: i == 3
                  ? AnimatedSwitcher(
                      duration: VaultTheme.motion,
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutBack,
                        ),
                        child: child,
                      ),
                      child: Badge.count(
                        key: ValueKey(s.count),
                        count: s.count,
                        isLabelVisible: s.count > 0,
                        child: Icon(e.$2),
                      ),
                    )
                  : Icon(e.$2),
              label: e.$3,
            ),
        ],
      ),
    );
  }
}
