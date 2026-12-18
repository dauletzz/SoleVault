import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../theme/surfaces.dart';
import '../../theme/vault_theme.dart';
import '../../features/profile/presentation/shop_cubit.dart';
import '../format.dart';

export 'package:flutter/material.dart';
export 'package:flutter_bloc/flutter_bloc.dart';
export 'package:go_router/go_router.dart';
export 'package:flutter_animate/flutter_animate.dart' hide Effect;
export 'package:solevault/theme/surfaces.dart';
export 'package:solevault/theme/vault_theme.dart';
export '../data/vault.dart' show Data, nonce;
export '../../features/profile/presentation/shop_cubit.dart';
export '../../features/product/domain/sneaker.dart';

extension View on BuildContext {
  ShopCubit get shop => read<ShopCubit>();
  ShopState get s => shop.state;
  String tr(String ru, String kz, String en) => switch (s.language) {
    'kz' => kz,
    'en' => en,
    _ => ru,
  };
  String money(int kzt) => switch (s.currency) {
    'USD' => '\$${(kzt / 500).toStringAsFixed(2)}',
    'EUR' => '€${(kzt / 550).toStringAsFixed(2)}',
    _ => tenge(kzt),
  };
  void say(String text, {VoidCallback? undo}) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          action: undo == null
              ? null
              : SnackBarAction(
                  label: tr('Вернуть', 'Қайтару', 'Undo'),
                  onPressed: undo,
                ),
        ),
      );
  }

  Future<void> page(String path) async {
    await push<void>(path);
  }
}

const gap = SizedBox(height: 16);
const sm = SizedBox(height: 8);
const pad = EdgeInsets.fromLTRB(18, 10, 18, 32);
String dateText(DateTime time) =>
    '${time.day.toString().padLeft(2, '0')}.${time.month.toString().padLeft(2, '0')}.${time.year}';
Future<String?> pick(BuildContext context) async {
  final camera = await showModalBottomSheet<bool>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final flag in [false, true])
            ListTile(
              leading: Icon(
                flag
                    ? Icons.photo_camera_outlined
                    : Icons.photo_library_outlined,
              ),
              title: Text(
                flag
                    ? c.tr('Камера', 'Камера', 'Camera')
                    : c.tr('Галерея', 'Галерея', 'Gallery'),
              ),
              onTap: () => Navigator.pop(c, flag),
            ),
        ],
      ),
    ),
  );
  if (camera == null) return null;
  try {
    final bytes = await const MethodChannel(
      'solevault/device',
    ).invokeMethod<Uint8List>('photo', camera);
    return bytes == null ? null : base64Encode(bytes);
  } catch (_) {
    if (context.mounted) {
      context.say(
        context.tr(
          'Не удалось получить фото',
          'Сурет ашылмады',
          'Photo unavailable',
        ),
      );
    }
    return null;
  }
}

class Screen extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? bottom;
  final bool back;
  const Screen(
    this.title,
    this.body, {
    this.actions = const [],
    this.bottom,
    this.back = true,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Atmosphere(
    child: Scaffold(
      appBar: AppBar(
        title: Text(title),
        automaticallyImplyLeading: back,
        actions: actions,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: SizedBox.expand(child: body),
          ),
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: bottom,
              ),
            ),
    ),
  );
}

class ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? tap;
  final IconData icon;
  const ActionButton(
    this.label,
    this.tap, {
    this.icon = Icons.arrow_forward_rounded,
    super.key,
  });
  @override
  Widget build(BuildContext context) => PressScale(
    child: FilledButton.icon(
      onPressed: tap,
      iconAlignment: IconAlignment.end,
      icon: Icon(icon),
      label: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class Picture extends StatefulWidget {
  final String url;
  final double radius;
  final String? hero;
  final String label;
  const Picture(
    this.url, {
    this.hero,
    this.radius = 20,
    this.label = '',
    super.key,
  });
  @override
  State<Picture> createState() => _PictureState();
}

class _PictureState extends State<Picture> {
  int nonce = 0;
  @override
  Widget build(BuildContext context) {
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Semantics(
        label: widget.label,
        image: true,
        child: CachedNetworkImage(
          key: ValueKey((widget.url, nonce)),
          imageUrl: widget.url,
          fit: BoxFit.cover,
          alignment: Alignment.bottomCenter,
          width: double.infinity,
          height: double.infinity,
          fadeInDuration: const Duration(milliseconds: 200),
          placeholder: (_, url) => const Skeleton(),
          errorWidget: (c, url, error) => ColoredBox(
            color: c.palette.panel,
            child: Center(
              child: IconButton(
                tooltip: c.tr('Повторить', 'Қайталау', 'Retry'),
                onPressed: () async {
                  await CachedNetworkImageProvider(url).evict();
                  if (mounted) setState(() => nonce++);
                },
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        ),
      ),
    );
    return widget.hero == null ? photo : Hero(tag: widget.hero!, child: photo);
  }
}

class Empty extends StatelessWidget {
  final String title, caption;
  final VoidCallback? tap;
  final IconData icon;
  const Empty(
    this.title, {
    this.caption = '',
    this.tap,
    this.icon = Icons.shopping_bag_outlined,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: pad,
      child: Column(
        children: [
          SizedBox(
            width: 190,
            height: 168,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (int i = 0; i < 3; i++)
                  Transform.rotate(
                    angle: .28 * i,
                    child: Container(
                      width: 148 - i * 18,
                      height: 148 - i * 18,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(42),
                        border: Border.all(
                          color: context.palette.accent.withValues(
                            alpha: .18 + i * .16,
                          ),
                        ),
                        color: context.palette.panel.withValues(alpha: .15),
                      ),
                    ),
                  ),
                Icon(icon, size: 64, color: context.palette.accent),
                const Positioned(
                  right: 12,
                  top: 16,
                  child: Icon(Icons.auto_awesome),
                ),
              ],
            ),
          ),
          gap,
          Text(
            title,
            style: context.type.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (caption.isNotEmpty) ...[
            sm,
            Text(caption, textAlign: TextAlign.center),
          ],
          if (tap != null) ...[
            gap,
            ActionButton(context.tr('В каталог', 'Каталогқа', 'Explore'), tap),
          ],
        ],
      ),
    ),
  );
}

class Heart extends StatelessWidget {
  final String id;
  const Heart(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final liked = context.select<ShopCubit, bool>(
      (c) => c.state.likes.contains(id),
    );
    return IconButton.filled(
      tooltip: context.tr('Избранное', 'Таңдаулылар', 'Favorites'),
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xdd111323),
        foregroundColor: liked ? const Color(0xffff647e) : Colors.white,
      ),
      onPressed: () => context.shop.toggle('likes', id),
      icon: AnimatedSwitcher(
        duration: VaultTheme.motion,
        transitionBuilder: (w, a) => ScaleTransition(
          scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
          child: w,
        ),
        child: Icon(
          liked ? Icons.favorite : Icons.favorite_outline,
          key: ValueKey(liked),
          size: 20,
        ),
      ),
    );
  }
}

class BagIcon extends StatelessWidget {
  final GlobalKey? target;
  const BagIcon({this.target, super.key});
  @override
  Widget build(BuildContext context) {
    final count = context.select<ShopCubit, int>((c) => c.state.count);
    return IconButton(
      tooltip: context.tr('Корзина', 'Себет', 'Bag'),
      onPressed: () => context.push('/bag'),
      icon: Container(
        key: target,
        child: AnimatedSwitcher(
          duration: VaultTheme.motion,
          transitionBuilder: (w, a) => ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
            child: w,
          ),
          child: Badge.count(
            key: ValueKey(count),
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: context.palette.accent,
            textColor: context.palette.onAccent,
            child: const Icon(Icons.shopping_bag_outlined),
          ),
        ),
      ),
    );
  }
}

class BlockTitle extends StatelessWidget {
  final String label;
  final VoidCallback? more;
  const BlockTitle(this.label, {this.more, super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Expanded(child: Text(label, style: context.type.titleLarge)),
        if (more != null)
          IconButton(onPressed: more, icon: const Icon(Icons.arrow_forward)),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext c, String text) async =>
    await showDialog<bool>(
      context: c,
      builder: (ctx) => AlertDialog(
        title: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(c.tr('Нет', 'Жоқ', 'No')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(c.tr('Да', 'Иә', 'Yes')),
          ),
        ],
      ),
    ) ??
    false;
