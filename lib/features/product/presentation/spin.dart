import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/presentation/ui.dart';

class Turntable extends StatefulWidget {
  final Sneaker shoe;
  final Colorway variant;

  const Turntable(this.shoe, this.variant, {super.key});

  @override
  State<Turntable> createState() => _TurntableState();
}

class _TurntableState extends State<Turntable>
    with SingleTickerProviderStateMixin {
  late final PageController _pages;
  late final AnimationController _ambient;

  Timer? _timer;

  int _current = 0;
  bool _playing = false;
  bool _reduceMotion = false;

  static const int _cycles = 1000;

  List<Uri> get _photos => widget.variant.photos;

  int get _count => _photos.length;

  int get _start => _count * _cycles;

  @override
  void initState() {
    super.initState();

    _pages = PageController(initialPage: _start, viewportFraction: 1);

    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    _reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (_reduceMotion) {
      _ambient.stop();
      _timer?.cancel();
      _playing = false;
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant Turntable oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.variant.id != widget.variant.id ||
        oldWidget.shoe.id != widget.shoe.id) {
      _timer?.cancel();
      _playing = false;
      _current = 0;

      if (_pages.hasClients) {
        _pages.jumpToPage(_start);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _stopPlayback() {
    _timer?.cancel();

    if (_playing && mounted) {
      setState(() => _playing = false);
    }
  }

  void _move(int direction) {
    if (!_pages.hasClients || _count < 2) return;

    final page = (_pages.page ?? _start.toDouble()).round();
    final next = page + direction;

    if (next < 0) {
      _pages.jumpToPage(_start);
      _move(direction);
      return;
    }

    if (_reduceMotion) {
      _pages.jumpToPage(next);
      return;
    }

    _pages.animateToPage(
      next,
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
    );
  }

  void _togglePlayback() {
    if (_playing) {
      _stopPlayback();
      return;
    }

    if (_count < 2) return;

    setState(() => _playing = true);

    _move(1);

    _timer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!mounted || !_pages.hasClients) return;

      if (ModalRoute.of(context)?.isCurrent != true) {
        _stopPlayback();
        return;
      }

      _move(1);
    });
  }

  void _openFullscreen() {
    _stopPlayback();

    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (_) => _StudioFullscreen(
        photos: _photos,
        initialIndex: _current,
        title: widget.shoe.title,
      ),
    );
  }

  void _selectFrame(int target) {
    _stopPlayback();

    if (!_pages.hasClients) return;

    final page = (_pages.page ?? _start.toDouble()).round();

    var difference = target - _current;

    if (difference > _count / 2) {
      difference -= _count;
    }

    if (difference < -_count / 2) {
      difference += _count;
    }

    final next = page + difference;

    if (_reduceMotion || next < 0) {
      _pages.jumpToPage(_start + target);
      return;
    }

    _pages.animateToPage(
      next,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    final accent = dark ? const Color(0xFFBDFF45) : const Color(0xFF416B00);

    final textColor = dark ? Colors.white : const Color(0xFF121A30);

    final hasTransparentPhotos = widget.shoe.id.startsWith('dj');

    if (_photos.isEmpty) {
      return Center(
        child: Text(
          context.tr(
            'Фотографии недоступны',
            'Фотосуреттер қолжетімсіз',
            'Photos unavailable',
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF101728) : const Color(0xFFE8EDF5),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: textColor.withValues(alpha: .12)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _StudioBackground(
                  animation: _ambient,
                  dark: dark,
                  accent: accent,
                  shoeColor: Color(widget.variant.tone.argb),
                ),
              ),
            ),

            if (hasTransparentPhotos)
              Positioned(
                left: 0,
                right: 0,
                top: 54,
                bottom: 62,
                child: IgnorePointer(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        widget.shoe.brand.toUpperCase(),
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 108,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -5,
                          color: textColor.withValues(alpha: .055),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            if (hasTransparentPhotos)
              Positioned(
                left: 38,
                right: 38,
                bottom: 56,
                height: 38,
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _ambient,
                    builder: (context, child) {
                      final wave = math.sin(_ambient.value * math.pi * 2);

                      return Transform.scale(
                        scale: 1 + wave * .045,
                        child: child,
                      );
                    },
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(100),
                        gradient: RadialGradient(
                          colors: [
                            Colors.black.withValues(alpha: .28),
                            Colors.black.withValues(alpha: 0),
                          ],
                          radius: .65,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            Positioned(
              left: 0,
              right: 0,
              top: 37,
              bottom: 48,
              child: NotificationListener<ScrollStartNotification>(
                onNotification: (notification) {
                  if (notification.dragDetails != null) {
                    _stopPlayback();
                  }

                  return false;
                },
                child: PageView.builder(
                  controller: _pages,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (page) {
                    setState(() {
                      _current = page % _count;
                    });
                  },
                  itemBuilder: (context, page) {
                    final frame = page % _count;

                    return AnimatedBuilder(
                      animation: _pages,
                      builder: (context, child) {
                        double difference = 0;

                        if (_pages.hasClients &&
                            _pages.position.hasContentDimensions) {
                          difference = ((_pages.page ?? page.toDouble()) - page)
                              .clamp(-1.0, 1.0)
                              .toDouble();
                        }

                        final distance = difference.abs();

                        if (_reduceMotion) {
                          return child!;
                        }

                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .0014)
                            ..rotateY(difference * .55)
                            ..rotateZ(difference * .055),
                          child: Transform.scale(
                            scale: 1 - distance * .17,
                            child: Opacity(
                              opacity: 1 - distance * .55,
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: AnimatedBuilder(
                        animation: _ambient,
                        builder: (context, child) {
                          final wave = math.sin(_ambient.value * math.pi * 2);

                          return Transform.translate(
                            offset: Offset(
                              0,
                              hasTransparentPhotos ? wave * 4 : 0,
                            ),
                            child: child,
                          );
                        },
                        child: GestureDetector(
                          onTap: _openFullscreen,
                          behavior: HitTestBehavior.opaque,
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: hasTransparentPhotos ? 4 : 14,
                              vertical: 3,
                            ),
                            child: _StudioImage(
                              key: ValueKey(_photos[frame].toString()),
                              url: _photos[frame].toString(),
                              title: widget.shoe.title,
                              transparent: hasTransparentPhotos,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            Positioned(
              top: 8,
              left: 14,
              right: 8,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: accent.withValues(alpha: .25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.threesixty_rounded, color: accent, size: 17),
                        const SizedBox(width: 5),
                        Text(
                          'SV STUDIO',
                          style: TextStyle(
                            color: accent,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _openFullscreen,
                    tooltip: context.tr(
                      'На весь экран',
                      'Толық экран',
                      'Fullscreen',
                    ),
                    icon: Icon(
                      Icons.fullscreen_rounded,
                      color: textColor,
                      size: 25,
                    ),
                  ),
                ],
              ),
            ),

            Positioned(
              left: 8,
              right: 8,
              bottom: 4,
              child: Row(
                children: [
                  IconButton(
                    tooltip: context.tr(
                      'Предыдущий ракурс',
                      'Алдыңғы көрініс',
                      'Previous view',
                    ),
                    onPressed: () {
                      _stopPlayback();
                      _move(-1);
                    },
                    icon: Icon(Icons.chevron_left_rounded, color: textColor),
                  ),

                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_count, (index) {
                          final selected = index == _current;

                          return Flexible(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _selectFrame(index),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                  vertical: 12,
                                ),
                                child: Center(
                                  widthFactor: 1,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 280),
                                    curve: Curves.easeOutCubic,
                                    width: selected ? 26 : 7,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? accent
                                          : textColor.withValues(alpha: .21),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: context.tr(
                      'Следующий ракурс',
                      'Келесі көрініс',
                      'Next view',
                    ),
                    onPressed: () {
                      _stopPlayback();
                      _move(1);
                    },
                    icon: Icon(Icons.chevron_right_rounded, color: textColor),
                  ),

                  const SizedBox(width: 3),

                  Material(
                    color: accent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _togglePlayback,
                      child: SizedBox.square(
                        dimension: 40,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) {
                            return ScaleTransition(
                              scale: animation,
                              child: child,
                            );
                          },
                          child: Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            key: ValueKey(_playing),
                            color: dark
                                ? const Color(0xFF101510)
                                : Colors.white,
                            size: 25,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 6),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudioImage extends StatefulWidget {
  final String url;
  final String title;
  final bool transparent;

  const _StudioImage({
    required this.url,
    required this.title,
    required this.transparent,
    super.key,
  });

  @override
  State<_StudioImage> createState() => _StudioImageState();
}

class _StudioImageState extends State<_StudioImage> {
  int _retry = 0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.transparent ? 0 : 20),
      child: CachedNetworkImage(
        key: ValueKey((widget.url, _retry)),
        imageUrl: widget.url,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        fadeInDuration: const Duration(milliseconds: 220),
        fadeOutDuration: const Duration(milliseconds: 120),
        imageBuilder: (context, provider) {
          return Semantics(
            image: true,
            label: widget.title,
            child: Image(
              image: provider,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              filterQuality: FilterQuality.high,
              gaplessPlayback: true,
            ),
          );
        },
        placeholder: (context, url) => const Center(
          child: FractionallySizedBox(
            widthFactor: .7,
            heightFactor: .55,
            child: Skeleton(),
          ),
        ),
        errorWidget: (context, url, error) {
          return Center(
            child: IconButton.filledTonal(
              tooltip: context.tr(
                'Повторить загрузку',
                'Қайта жүктеу',
                'Retry',
              ),
              onPressed: () async {
                await CachedNetworkImage.evictFromCache(widget.url);

                if (mounted) {
                  setState(() => _retry++);
                }
              },
              icon: const Icon(Icons.refresh_rounded),
            ),
          );
        },
      ),
    );
  }
}

class _StudioBackground extends CustomPainter {
  final Animation<double> animation;
  final bool dark;
  final Color accent;
  final Color shoeColor;

  _StudioBackground({
    required this.animation,
    required this.dark,
    required this.accent,
    required this.shoeColor,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final t = animation.value * math.pi * 2;

    final rect = Offset.zero & size;

    final background = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF202B45), Color(0xFF111A30), Color(0xFF101321)]
            : const [Color(0xFFF3F6FF), Color(0xFFE5EBF7), Color(0xFFDDE5F1)],
      ).createShader(rect);

    canvas.drawRect(rect, background);

    final glowCenter = Offset(
      size.width * (.52 + .09 * math.sin(t)),
      size.height * (.39 + .06 * math.cos(t)),
    );

    final glowRect = Rect.fromCircle(
      center: glowCenter,
      radius: size.shortestSide * .68,
    );

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          shoeColor.withValues(alpha: dark ? .24 : .12),
          shoeColor.withValues(alpha: 0),
        ],
      ).createShader(glowRect);

    canvas.drawRect(rect, glow);

    final ambientRect = Rect.fromCircle(
      center: Offset(size.width * .1, size.height * .94),
      radius: size.width * .6,
    );

    final ambient = Paint()
      ..shader = RadialGradient(
        colors: [
          accent.withValues(alpha: dark ? .10 : .07),
          accent.withValues(alpha: 0),
        ],
      ).createShader(ambientRect);

    canvas.drawRect(rect, ambient);

    final center = Offset(size.width / 2, size.height * .75);

    final orbit = Rect.fromCenter(
      center: center,
      width: size.width * .80,
      height: size.height * .13,
    );

    final orbitPaint = Paint()
      ..color = accent.withValues(alpha: .18)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    canvas.drawOval(orbit, orbitPaint);

    final orbitGlow = Paint()
      ..color = accent.withValues(alpha: .7)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    canvas.drawArc(orbit, t, math.pi * .42, false, orbitGlow);

    final dot = Offset(
      center.dx + orbit.width / 2 * math.cos(t),
      center.dy + orbit.height / 2 * math.sin(t),
    );

    canvas.drawCircle(dot, 5, Paint()..color = accent.withValues(alpha: .14));

    canvas.drawCircle(dot, 2.2, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _StudioBackground oldDelegate) {
    return oldDelegate.dark != dark ||
        oldDelegate.accent != accent ||
        oldDelegate.shoeColor != shoeColor ||
        oldDelegate.animation != animation;
  }
}

class _StudioFullscreen extends StatefulWidget {
  final List<Uri> photos;
  final int initialIndex;
  final String title;

  const _StudioFullscreen({
    required this.photos,
    required this.initialIndex,
    required this.title,
  });

  @override
  State<_StudioFullscreen> createState() => _StudioFullscreenState();
}

class _StudioFullscreenState extends State<_StudioFullscreen> {
  late final PageController _controller;

  late int _current;

  bool _zoomed = false;

  @override
  void initState() {
    super.initState();

    _current = widget.initialIndex;

    _controller = PageController(initialPage: _current);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: const Color(0xFF101421),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const CloseButton(color: Colors.white),
                ],
              ),
            ),

            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: widget.photos.length,
                physics: _zoomed
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                onPageChanged: (index) {
                  setState(() => _current = index);
                },
                itemBuilder: (context, index) {
                  return _ZoomPhoto(
                    key: ValueKey(widget.photos[index].toString()),
                    url: widget.photos[index].toString(),
                    title: widget.title,
                    onZoomChanged: (value) {
                      if (!mounted || _zoomed == value) return;

                      setState(() => _zoomed = value);
                    },
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                '${_current + 1} / ${widget.photos.length}',
                style: const TextStyle(
                  color: Color(0xFFBDFF45),
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Text(
                context.tr(
                  'Двойное касание для увеличения',
                  'Үлкейту үшін екі рет түртіңіз',
                  'Double tap to zoom',
                ),
                style: const TextStyle(color: Colors.white60, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomPhoto extends StatefulWidget {
  final String url;
  final String title;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomPhoto({
    required this.url,
    required this.title,
    required this.onZoomChanged,
    super.key,
  });

  @override
  State<_ZoomPhoto> createState() => _ZoomPhotoState();
}

class _ZoomPhotoState extends State<_ZoomPhoto> {
  final TransformationController _transform = TransformationController();

  Offset _tap = Offset.zero;

  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(_handleZoom);
  }

  void _handleZoom() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;

    if (zoomed != _zoomed) {
      _zoomed = zoomed;
      widget.onZoomChanged(zoomed);
    }
  }

  void _doubleTap() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }

    const scale = 2.5;

    final matrix = Matrix4.diagonal3Values(scale, scale, 1);

    matrix.setEntry(0, 3, -_tap.dx * (scale - 1));
    matrix.setEntry(1, 3, -_tap.dy * (scale - 1));

    _transform.value = matrix;
  }

  @override
  void dispose() {
    _transform.removeListener(_handleZoom);
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) {
        _tap = details.localPosition;
      },
      onDoubleTap: _doubleTap,
      child: InteractiveViewer(
        transformationController: _transform,
        minScale: 1,
        maxScale: 5,
        panEnabled: _zoomed,
        child: _StudioImage(
          url: widget.url,
          title: widget.title,
          transparent: true,
        ),
      ),
    );
  }
}
