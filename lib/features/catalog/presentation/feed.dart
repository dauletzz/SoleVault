import 'package:http/http.dart' as http;
import '../../../core/presentation/ui.dart';
import '../data/cloud_catalog.dart';

enum FeedPhase { loading, live, failed, offline }

class FeedCubit extends Cubit<FeedPhase> {
  final ShopCubit shop;
  final http.Client client;
  FeedCubit(this.shop, this.client) : super(FeedPhase.loading);
  bool busy = false;
  Future<void> refresh() async {
    if (busy || isClosed) return;
    busy = true;
    final owner = shop.state.user.id;
    emit(FeedPhase.loading);
    try {
      final feed = await CloudCatalog(client).fetch();
      if (isClosed || shop.state.user.id != owner) return;
      final ok = await shop.mergeCloud(feed);
      if (!isClosed) emit(ok ? FeedPhase.live : FeedPhase.failed);
    } catch (_) {
      if (!isClosed) emit(FeedPhase.failed);
    } finally {
      busy = false;
    }
  }

  void offline() => emit(FeedPhase.offline);
  @override
  Future<void> close() {
    client.close();
    return super.close();
  }
}

class FeedGate extends StatelessWidget {
  final Widget child;
  final http.Client Function()? createClient;
  const FeedGate({required this.child, this.createClient, super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) =>
        FeedCubit(c.shop, createClient?.call() ?? http.Client())..refresh(),
    child: BlocBuilder<FeedCubit, FeedPhase>(
      builder: (c, phase) {
        final feed = c.read<FeedCubit>();
        final t = c.tr;
        if (phase == FeedPhase.loading) {
          return Screen(
            t('Каталог', 'Каталог', 'Catalog'),
            const Center(child: CircularProgressIndicator()),
            back: false,
          );
        }
        if (phase == FeedPhase.failed) {
          return Screen(
            'SoleVault',
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 52),
                    sm,
                    Text(
                      t(
                        'Не удалось обновить каталог',
                        'Каталог жаңартылмады',
                        'Could not update catalog',
                      ),
                      textAlign: TextAlign.center,
                      style: Theme.of(c).textTheme.titleLarge,
                    ),
                    sm,
                    FilledButton.icon(
                      onPressed: feed.refresh,
                      icon: const Icon(Icons.refresh),
                      label: Text(t('Повторить', 'Қайталау', 'Retry')),
                    ),
                    TextButton(
                      onPressed: feed.offline,
                      child: Text(
                        t(
                          'Открыть сохранённые товары',
                          'Сақталған тауарлар',
                          'Browse offline',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            back: false,
          );
        }
        return child;
      },
    ),
  );
}

class FeedStatus extends StatelessWidget {
  const FeedStatus({super.key});
  @override
  Widget build(BuildContext c) {
    final online = c.watch<FeedCubit>().state == FeedPhase.live;
    return Row(
      children: [
        Icon(
          online ? Icons.cloud_done_outlined : Icons.cloud_off_outlined,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            online
                ? c.tr(
                    'Обновлено · DummyJSON',
                    'Жаңартылды · DummyJSON',
                    'Updated · DummyJSON',
                  )
                : c.tr('Офлайн', 'Офлайн', 'Offline'),
          ),
        ),
        IconButton(
          tooltip: c.tr('Обновить', 'Жаңарту', 'Refresh'),
          onPressed: c.read<FeedCubit>().refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    );
  }
}
