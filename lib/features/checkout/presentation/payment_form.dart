import 'dart:math' as math;
import 'package:flutter/services.dart';
import '../../../core/presentation/ui.dart';
import '../data/payment.dart';

class Groups extends TextInputFormatter {
  final bool date;
  const Groups({this.date = false});
  String format(String raw) {
    var d = raw.replaceAll(RegExp(r'\D'), '');
    d = d.substring(0, math.min(d.length, date ? 4 : 16));
    if (date) {
      return d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    }
    return [
      for (int i = 0; i < d.length; i += 4)
        d.substring(i, math.min(i + 4, d.length)),
    ].join(' ');
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue old,
    TextEditingValue next,
  ) {
    final raw = next.text;
    final value = format(raw);
    final cursor = format(
      raw.substring(0, next.selection.end.clamp(0, raw.length)),
    ).length;
    return TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

class PaymentForm extends StatefulWidget {
  final ValueChanged<Data> changed;
  final bool offerSave;
  const PaymentForm(this.changed, {this.offerSave = true, super.key});
  @override
  State<PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<PaymentForm> {
  final number = TextEditingController(),
      date = TextEditingController(),
      cvv = TextEditingController();
  final focus = FocusNode();
  bool save = false;
  @override
  void initState() {
    super.initState();
    focus.addListener(redraw);
  }

  void redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    focus.removeListener(redraw);
    focus.dispose();
    number.dispose();
    cvv.dispose();
    date.dispose();
    super.dispose();
  }

  void notify() {
    redraw();
    final n = number.text.replaceAll(' ', '');
    widget.changed({
      'last': n.length >= 4 ? n.substring(n.length - 4) : '',
      'type': networkOf(n)?.name ?? '',
      'save': save,
    });
  }

  @override
  Widget build(BuildContext c) {
    final t = c.tr;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t(
            'Демо. Используйте вымышленную карту.',
            'Тек сынақ картасын қолданыңыз.',
            'Demo. Use test data only.',
          ),
        ),
        TextButton(
          onPressed: () {
            number.text = '4242 4242 4242 4242';
            date.text = '12/35';
            cvv.text = '123';
            notify();
          },
          child: Text(
            t(
              'Подставить тестовую Visa',
              'Сынақ Visa картасы',
              'Fill test Visa',
            ),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: focus.hasFocus ? math.pi : 0),
          duration: 480.ms,
          curve: Curves.easeInOut,
          builder: (c, v, _) {
            final back = v > math.pi / 2;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .001)
                ..rotateY(v)
                ..rotateY(back ? math.pi : 0),
              child: Container(
                height: 185,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(23),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xff5724b4),
                      Color(0xff165482),
                      Color(0xff066660),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: DefaultTextStyle(
                  style: c.type.titleMedium!.copyWith(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: back
                        ? [
                            Container(height: 44, color: Colors.black87),
                            Text(
                              'CVV    ${"•" * cvv.text.length}',
                              textAlign: TextAlign.end,
                            ),
                            const Text('SOLEVAULT   /   DEMO'),
                          ]
                        : [
                            Text(
                              'SoleVault     ${networkOf(number.text)?.name.toUpperCase() ?? "CARD"}',
                            ),
                            const Icon(
                              Icons.contactless_outlined,
                              color: Colors.white,
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                number.text.isEmpty
                                    ? '••••  ••••  ••••  ••••'
                                    : number.text,
                                style: const TextStyle(
                                  fontSize: 23,
                                  letterSpacing: 2,
                                ),
                              ),
                            ),
                            Text(date.text.isEmpty ? 'MM / YY' : date.text),
                          ],
                  ),
                ),
              ),
            );
          },
        ),
        gap,
        TextFormField(
          controller: number,
          decoration: InputDecoration(
            labelText: t('Номер карты', 'Карта нөмірі', 'Card number'),
          ),
          keyboardType: TextInputType.number,
          inputFormatters: [const Groups()],
          onChanged: (_) => notify(),
          validator: (v) =>
              validCard(v ?? '') ? null : 'Visa / Mastercard · 16',
        ),
        sm,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: date,
                keyboardType: TextInputType.number,
                inputFormatters: [const Groups(date: true)],
                onChanged: (_) => notify(),
                decoration: const InputDecoration(labelText: 'MM/YY'),
                validator: (v) =>
                    validExpiry(v ?? '', DateTime.now()) ? null : 'MM/YY',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: cvv,
                focusNode: focus,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                onChanged: (_) => notify(),
                decoration: const InputDecoration(labelText: 'CVV'),
                validator: (v) => v?.length == 3 ? null : 'CVV · 3',
              ),
            ),
          ],
        ),
        if (widget.offerSave)
          CheckboxListTile(
            value: save,
            onChanged: (v) {
              save = v!;
              notify();
            },
            title: Text(
              t(
                'Сохранить маску карты',
                'Карта маскасын сақтау',
                'Save masked card',
              ),
            ),
          ),
      ],
    );
  }
}
