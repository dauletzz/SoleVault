import 'dart:math' as math;
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../core/presentation/ui.dart';
import '../../../theme/appearance_cubit.dart';
import '../domain/account.dart';
import '../domain/auth_repository.dart';
import 'gate.dart';

class Launch extends StatelessWidget {
  const Launch({super.key});
  @override
  Widget build(BuildContext c) => Atmosphere(
    child: Scaffold(
      body: Center(
        child: BlocBuilder<GateCubit, Gate>(
          builder: (c, g) {
            if (g == Gate.broken) {
              return Padding(
                padding: pad,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Не удалось открыть хранилище. Проверьте доступ к устройству.',
                    ),
                    gap,
                    ActionButton('Повторить', c.read<GateCubit>().boot),
                    TextButton(
                      onPressed: () async {
                        try {
                          await c.read<GateCubit>().logout();
                        } catch (_) {
                          if (c.mounted) c.say('Хранилище недоступно');
                        }
                      },
                      child: const Text('Выйти из аккаунта'),
                    ),
                  ],
                ),
              );
            }
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 2250),
              builder: (c, t, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform.translate(
                    offset: Offset(0, -18 * t),
                    child: CustomPaint(
                      size: const Size(250, 125),
                      painter: _Thread(t, c.palette.accent),
                    ),
                  ),
                  FittedBox(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final (i, letter) in 'SoleVault'.split('').indexed)
                          Builder(
                            builder: (c) {
                              final v = Curves.easeOutCubic.transform(
                                ((t - .36 - i * .036) * 3.6).clamp(0.0, 1.0),
                              );
                              return Transform.translate(
                                offset: Offset(
                                  (1 - v) * (i - 4) * 19,
                                  (1 - v) * (i.isEven ? -64 : 40),
                                ),
                                child: Opacity(
                                  opacity: v,
                                  child: Text(
                                    letter,
                                    style: c.type.displaySmall!.copyWith(
                                      fontSize: 52,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  sm,
                  Opacity(
                    opacity: t * t,
                    child: Text(
                      'S N E A K E R    C L U B',
                      style: c.type.labelSmall,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _Thread extends CustomPainter {
  final double t;
  final Color color;
  _Thread(this.t, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = color;
    final sole = Path()
      ..moveTo(10, 84)
      ..quadraticBezierTo(100, 105, 238, 80)
      ..quadraticBezierTo(246, 90, 215, 101)
      ..quadraticBezierTo(120, 122, 13, 102)
      ..close();
    final upper = Path()
      ..moveTo(10, 83)
      ..lineTo(21, 26)
      ..quadraticBezierTo(47, 61, 88, 20)
      ..cubicTo(130, 27, 142, 54, 204, 56)
      ..quadraticBezierTo(231, 57, 238, 80);
    final lines = [
      sole,
      upper,
      for (var i = 0; i < 5; i++)
        Path()
          ..moveTo(91 + i * 11, 30 + i * 5)
          ..lineTo(75 + i * 11, 56 + i * 4),
    ];
    for (final (i, path) in lines.indexed) {
      final v = ((t - i * .065) * 2.1).clamp(0.0, 1.0);
      final metric = path.computeMetrics().first;
      canvas.save();
      canvas.translate(
        (1 - v) * (i.isEven ? -80 : 70),
        math.sin(i + 1) * (1 - v) * 55,
      );
      canvas.drawPath(
        metric.extractPath(0, metric.length * v),
        paint..color = color.withValues(alpha: v),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Thread old) => old.t != t || old.color != color;
}

class Intro extends StatefulWidget {
  const Intro({super.key});
  @override
  State<Intro> createState() => _IntroState();
}

class _IntroState extends State<Intro> {
  final pager = PageController();
  int index = 0;
  @override
  void dispose() {
    pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final gate = c.read<GateCubit>();
    final info = [
      (
        'Найди свою пару',
        '66 моделей. 13 брендов. Выбирай в своём ритме.',
        'assets/intro/one.jpg',
      ),
      (
        'Свайп решает',
        'Отмечай любимые модели в Sneaker Match и сравнивай их рядом.',
        'assets/intro/two.jpg',
      ),
      (
        'Успей на дроп',
        'Следи за релизами и открывай ежедневные награды клуба.',
        'assets/intro/three.jpg',
      ),
    ];
    return Atmosphere(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: pad,
            child: Column(
              children: [
                Row(
                  children: [
                    Text('SoleVault', style: c.type.titleLarge),
                    const Spacer(),
                    TextButton(
                      onPressed: gate.entered,
                      child: const Text('Пропустить'),
                    ),
                  ],
                ),
                Expanded(
                  child: PageView.builder(
                    controller: pager,
                    itemCount: 3,
                    onPageChanged: (i) => setState(() => index = i),
                    itemBuilder: (c, i) {
                      final entry = info[i];
                      return LayoutBuilder(
                        builder: (c, box) => SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              gap,
                              AnimatedBuilder(
                                animation: pager,
                                builder: (c, child) {
                                  final distance =
                                      (pager.hasClients &&
                                              pager
                                                  .position
                                                  .hasContentDimensions
                                          ? pager.page ?? 0
                                          : 0) -
                                      i;
                                  return Transform.translate(
                                    offset: Offset(
                                      distance * box.maxWidth * .38,
                                      0,
                                    ),
                                    child: Transform.rotate(
                                      angle: -.065 + distance * .17,
                                      child: child,
                                    ),
                                  );
                                },
                                child:
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(42),
                                        child: ColoredBox(
                                          color: Colors.white,
                                          child: Image.asset(
                                            entry.$3,
                                            height: (box.maxHeight * .55)
                                                .clamp(180, 430)
                                                .toDouble(),
                                            fit: BoxFit.contain,
                                            alignment: Alignment.center,
                                          ),
                                        ),
                                      ),
                                    ).animate().fadeIn().slide(
                                      begin: const Offset(.6, -.35),
                                      end: Offset.zero,
                                      duration: 730.ms,
                                      curve: Curves.easeOutCubic,
                                    ),
                              ),
                              gap,
                              Text(
                                '0${i + 1}   /   SOLEVAULT',
                                style: c.type.labelSmall!.copyWith(
                                  color: c.palette.accent,
                                ),
                              ),
                              sm,
                              Text(entry.$1, style: c.type.displaySmall),
                              gap,
                              Text(entry.$2, style: c.type.titleMedium),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                SmoothPageIndicator(
                  controller: pager,
                  count: 3,
                  effect: ExpandingDotsEffect(
                    dotWidth: 8,
                    dotHeight: 8,
                    activeDotColor: c.palette.accent,
                    dotColor: c.palette.line,
                  ),
                ),
                gap,
                SizedBox(
                  width: double.infinity,
                  child: ActionButton(
                    index == 2 ? 'Начать' : 'Далее',
                    () => index == 2
                        ? gate.entered()
                        : pager.nextPage(
                            duration: VaultTheme.motion,
                            curve: Curves.easeOut,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AuthPage extends StatefulWidget {
  final String mode;
  const AuthPage(this.mode, {super.key});
  @override
  State<AuthPage> createState() => _AuthState();
}

class _AuthState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  String email = '', password = '', name = '', pin = '', demo = '', error = '';
  bool hide = true, busy = false;
  bool get register => widget.mode == 'register';
  bool get reset => widget.mode == 'reset';
  bool get login => widget.mode == 'login';
  Future<void> submit([LoginMethod? method]) async {
    if (busy || method == null && !form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      busy = true;
      error = '';
    });
    final gate = context.read<GateCubit>(), a = gate.auth;
    try {
      if (reset) {
        if (demo.isEmpty) {
          final code = await a.challenge(email);
          if (mounted) setState(() => demo = code);
        } else {
          await a.reset(email, pin, password);
          if (mounted) {
            context.say('Пароль обновлён');
            context.go('/login');
          }
        }
      } else {
        final session = method != null
            ? await a.social(method)
            : register
            ? await a.register(name, email, password)
            : await a.login(email, password);
        if (mounted) {
          await gate.accept(session);
        } else {
          await a.logout();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = switch (e) {
            AuthIssue.duplicate => 'Этот адрес уже зарегистрирован',
            AuthIssue.credentials => 'Неверный адрес или пароль',
            AuthIssue.expired => 'Код неверный или устарел',
            AuthIssue.unknown => 'Аккаунт на этом устройстве не найден',
            AuthIssue.invalid => 'Проверьте данные',
            _ => 'Не удалось выполнить вход. Повторите попытку.',
          },
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final score = strength(password);
    return PopScope(
      canPop: login && !busy,
      onPopInvokedWithResult: (ok, result) {
        if (!ok && !busy) c.go('/login');
      },
      child: Atmosphere(
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: pad,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 500),
                  child: AbsorbPointer(
                    absorbing: busy,
                    child: Form(
                      key: form,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              if (!login)
                                IconButton(
                                  onPressed: () => c.go('/login'),
                                  icon: const Icon(Icons.arrow_back),
                                ),
                              Text('SoleVault', style: c.type.titleLarge),
                              const Spacer(),
                              IconButton(
                                onPressed: () =>
                                    c.read<AppearanceCubit>().setMode(
                                      Theme.of(c).brightness == Brightness.dark
                                          ? ThemeMode.light
                                          : ThemeMode.dark,
                                    ),
                                icon: const Icon(Icons.contrast),
                              ),
                            ],
                          ),
                          const SizedBox(height: 40),
                          Text(
                            login
                                ? 'С возвращением'
                                : register
                                ? 'Твой аккаунт'
                                : 'Восстановление',
                            style: c.type.displaySmall,
                          ),
                          sm,
                          Text(
                            login
                                ? 'Войди, чтобы продолжить подбор.'
                                : register
                                ? 'Создай локальный профиль клуба.'
                                : 'Укажи адрес локального аккаунта.',
                          ),
                          gap,
                          Glass(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (register) ...[
                                  TextFormField(
                                    decoration: const InputDecoration(
                                      labelText: 'Имя',
                                    ),
                                    maxLength: 36,
                                    onChanged: (v) => name = v,
                                    validator: (v) =>
                                        (v ?? '').trim().length < 2
                                        ? 'Минимум два символа'
                                        : null,
                                  ),
                                  sm,
                                ],
                                TextFormField(
                                  readOnly: demo.isNotEmpty,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.alternate_email),
                                  ),
                                  onChanged: (v) => email = v,
                                  validator: (v) => validEmail(v ?? '')
                                      ? null
                                      : 'Введите корректный email',
                                ),
                                if (demo.isNotEmpty) ...[
                                  gap,
                                  SelectableText('Демо-код · $demo  /  5 мин'),
                                  TextFormField(
                                    key: const ValueKey('pin'),
                                    keyboardType: TextInputType.number,
                                    maxLength: 6,
                                    decoration: const InputDecoration(
                                      labelText: 'Код из 6 цифр',
                                    ),
                                    onChanged: (v) => pin = v,
                                    validator: (v) =>
                                        v?.length == 6 ? null : 'Введите код',
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      setState(() {
                                        demo = '';
                                        pin = '';
                                      });
                                      await Future<void>.delayed(
                                        const Duration(milliseconds: 100),
                                      );
                                      if (mounted) submit();
                                    },
                                    child: const Text('Новый код'),
                                  ),
                                ],
                                if (!reset || demo.isNotEmpty) ...[
                                  gap,
                                  TextFormField(
                                    key: const ValueKey('password'),
                                    obscureText: hide,
                                    enableSuggestions: false,
                                    autocorrect: false,
                                    decoration: InputDecoration(
                                      labelText: reset
                                          ? 'Новый пароль'
                                          : 'Пароль',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: () =>
                                            setState(() => hide = !hide),
                                        icon: Icon(
                                          hide
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    onChanged: (v) =>
                                        setState(() => password = v),
                                    validator: (v) => validPassword(v ?? '')
                                        ? null
                                        : '8–128 символов, буквы и цифры',
                                  ),
                                  if (!login) ...[
                                    sm,
                                    LinearProgressIndicator(
                                      value: score / 5,
                                      color: score >= 4
                                          ? Colors.green
                                          : Colors.orange,
                                    ),
                                    sm,
                                    Text(
                                      [
                                        'Сила пароля',
                                        'Слабый',
                                        'Слабый',
                                        'Средний',
                                        'Хороший',
                                        'Сильный',
                                      ][score],
                                    ),
                                  ],
                                ],
                                if (login)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () => c.go('/reset'),
                                      child: const Text('Забыли пароль?'),
                                    ),
                                  ),
                                AnimatedSwitcher(
                                  duration: VaultTheme.motion,
                                  child: error.isEmpty
                                      ? const SizedBox.shrink()
                                      : Text(
                                          error,
                                          key: ValueKey(error),
                                          style: TextStyle(
                                            color: Theme.of(
                                              c,
                                            ).colorScheme.error,
                                          ),
                                        ).animate().shake(),
                                ),
                                gap,
                                if (busy)
                                  const Skeleton(height: 54)
                                else
                                  ActionButton(
                                    login
                                        ? 'Войти'
                                        : register
                                        ? 'Создать аккаунт'
                                        : demo.isEmpty
                                        ? 'Получить демо-код'
                                        : 'Сохранить пароль',
                                    () => submit(),
                                  ),
                              ],
                            ),
                          ),
                          if (login) ...[
                            gap,
                            Row(
                              children: [
                                for (final m in [
                                  LoginMethod.google,
                                  LoginMethod.apple,
                                ])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: OutlinedButton.icon(
                                        onPressed: () => submit(m),
                                        icon: m == LoginMethod.apple
                                            ? const Icon(Icons.apple)
                                            : Text(
                                                'G',
                                                style: c.type.titleMedium,
                                              ),
                                        label: Text(
                                          m == LoginMethod.apple
                                              ? 'Apple'
                                              : 'Google',
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              'Демо-вход · без внешних сервисов',
                              style: c.type.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            gap,
                            TextButton(
                              onPressed: () => submit(LoginMethod.guest),
                              child: const Text('Войти как гость'),
                            ),
                          ],
                          if (!reset)
                            TextButton(
                              onPressed: () =>
                                  c.go(login ? '/register' : '/login'),
                              child: Text(
                                login
                                    ? 'Создать аккаунт'
                                    : 'Уже есть аккаунт? Войти',
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
