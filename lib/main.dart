import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/routes.dart';
import 'core/data/vault.dart';
import 'core/presentation/ui.dart';
import 'features/auth/data/local_auth.dart';
import 'features/auth/presentation/gate.dart';
import 'features/catalog/data/local_catalog.dart';
import 'features/profile/data/shop_repository.dart';
import 'theme/appearance_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  final prefs = SharedPreferencesAsync();
  final appearance = await AppearanceCubit.restore(prefs);
  final vault = DeviceVault();
  final shop = ShopCubit(LocalShop(vault), LocalCatalog());
  final gate = GateCubit(LocalAuth(vault), prefs, shop);
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => appearance),
        BlocProvider(create: (_) => shop),
        BlocProvider(create: (_) => gate..boot()),
      ],
      child: const SoleVault(),
    ),
  );
}

class SoleVault extends StatefulWidget {
  const SoleVault({super.key});
  @override
  State<SoleVault> createState() => _AppState();
}

class _AppState extends State<SoleVault> {
  late final gate = context.read<GateCubit>();
  late final router = routes(gate);
  late final lifecycle = AppLifecycleListener(
    onResume: () {
      gate.check();
      context.shop.tick();
    },
  );
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final light = VaultTheme.build(Brightness.light),
      dark = VaultTheme.build(Brightness.dark);
  @override
  void initState() {
    super.initState();
    lifecycle;
  }

  @override
  void dispose() {
    lifecycle.dispose();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final lang = c.select<ShopCubit, String>((s) => s.state.language);
    final theme = c.watch<AppearanceCubit>().state;
    return BlocListener<ShopCubit, ShopState>(
      listenWhen: (a, b) =>
          a.user.id != b.user.id ||
          b.failed ||
          (a.data['dropSent'] != true &&
              b.data['dropSent'] == true &&
              b.alerts),
      listener: (c, b) {
        if (b.user.id.isEmpty) {
          messenger.currentState?.clearSnackBars();
          return;
        }
        if (b.failed) {
          messenger.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                c.tr(
                  'Ошибка сохранения. Попробуйте снова.',
                  'Сақтау қатесі',
                  'Could not save changes',
                ),
              ),
            ),
          );
        } else if (b.alerts &&
            b.notices.isNotEmpty &&
            b.notices.first['kind'] == 'drop' &&
            b.notices.length > (b.data['read'] ?? 0)) {
          final id = b.notices.first['product'];
          messenger.currentState?.showSnackBar(
            SnackBar(
              content: Text(
                c.tr(
                  'Новый дроп доступен!',
                  'Жаңа топтама!',
                  'New drop available!',
                ),
              ),
              action: SnackBarAction(
                label: c.tr('Открыть', 'Ашу', 'View'),
                onPressed: () => router.push('/shoe/$id'),
              ),
            ),
          );
        }
        return;
      },
      child: MaterialApp.router(
        routerConfig: router,
        scaffoldMessengerKey: messenger,
        title: 'SoleVault',
        theme: light,
        darkTheme: dark,
        themeMode: theme,
        themeAnimationDuration: VaultTheme.motion,
        debugShowCheckedModeBanner: false,
        locale: Locale(lang == 'kz' ? 'kk' : lang),
        supportedLocales: const [Locale('ru'), Locale('kk'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    );
  }
}
