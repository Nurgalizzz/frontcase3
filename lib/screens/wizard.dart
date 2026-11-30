import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/order_draft.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/calendar_sheet.dart';
import '../widgets/city_art.dart';
import '../widgets/common.dart';
import 'order_screen.dart';

// Мастер оформления: маршрут → (кто едет) → проживание → услуги → проверка.

Future<String?> editText(
  BuildContext context, {
  required String title,
  required String initial,
  List<String> suggestions = const [],
}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFEEF2FA),
      barrierColor: const Color(0x66222B36),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) {
        final controller = TextEditingController(text: initial);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 12 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.4)),
                  ),
                  GlassIconButton(icon: Icons.close_rounded, size: 34, onTap: () => Navigator.pop(ctx)),
                ]),
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontVariations: wght600),
                  onSubmitted: (v) => Navigator.pop(ctx, v),
                ),
                if (suggestions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in suggestions)
                        ActionChip(
                          label: Text(s),
                          labelStyle: const TextStyle(fontWeight: FontWeight.w500, fontVariations: wght500, color: AppColors.text),
                          backgroundColor: AppColors.glassStrong,
                          side: const BorderSide(color: AppColors.glassBorder),
                          shape: const StadiumBorder(),
                          onPressed: () => Navigator.pop(ctx, s),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Готово')),
              ],
            ),
          ),
        );
      },
    );

const _citySuggestions = ['Москва', 'Санкт-Петербург', 'Омск', 'Казань', 'Сочи', 'Калининград', 'Иркутск'];

/// Общий каркас экрана мастера.
class _WizardScaffold extends StatelessWidget {
  const _WizardScaffold({
    required this.title,
    required this.children,
    required this.bottom,
    this.step,
    this.showProgress = true,
  });

  final String title;
  final int? step;
  final bool showProgress;
  final List<Widget> children;
  final Widget bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: AppBackground(
          child: Column(
            children: [
              TopBar(
                title: title,
                trailing: step != null
                    ? Text('Шаг $step из 4', style: const TextStyle(fontSize: 12, color: AppColors.muted))
                    : null,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                  children: [
                    if (step != null && showProgress) ...[WizardProgress(step: step!), const SizedBox(height: 18)],
                    ...children,
                  ],
                ),
              ),
              bottom,
            ],
          ),
        ),
      );
}

// ---------------- Шаг 1: маршрут ----------------

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key, required this.draft});
  final OrderDraft draft;

  @override
  State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  OrderDraft get d => widget.draft;

  Future<void> _editCity(bool from) async {
    final v = await editText(context,
        title: from ? 'Откуда' : 'Куда', initial: from ? d.from : d.to, suggestions: _citySuggestions);
    if (v == null || v.trim().isEmpty) return;
    setState(() {
      if (from) {
        d.from = v.trim();
      } else {
        d.to = v.trim();
        d.hotelCity = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) => _WizardScaffold(
        title: 'Собрать поездку',
        step: 1,
        showProgress: false,
        bottom: BottomAction(children: [
          FilledButton(
            onPressed: () {
              if (d.travelers.any((t) => !t.isValid)) {
                showSnack(context, 'Укажите имя и фамилию путешественников');
                return;
              }
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => StayScreen(draft: d)));
            },
            child: const Text('К проживанию'),
          ),
        ]),
        children: [
          const Text('Начнём с направления и даты', style: TextStyle(fontSize: 13, color: AppColors.muted)),
          const SizedBox(height: 10),
          CityPhoto(city: cityFor(d.to), height: 112, radius: 20, banner: true),
          const SizedBox(height: 14),
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Stack(
              children: [
                Column(children: [
                  FieldRow(icon: Icons.place_outlined, label: 'Откуда', value: d.from, onTap: () => _editCity(true)),
                  const ThinDivider(),
                  FieldRow(icon: Icons.place_outlined, label: 'Куда', value: d.to, onTap: () => _editCity(false)),
                ]),
                Positioned(
                  right: 30,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: GlassIconButton(
                      icon: Icons.swap_vert_rounded,
                      circle: false,
                      size: 34,
                      onTap: () => setState(() {
                        final t = d.from;
                        d.from = d.to;
                        d.to = t;
                        d.hotelCity = null;
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              FieldRow(
                icon: Icons.calendar_today_outlined,
                label: 'Дата вылета',
                value: Fmt.full(d.date),
                onTap: () async {
                  final v = await pickDate(context, title: 'Дата вылета', subtitle: 'Выберите день вылета', initial: d.date);
                  if (v == null) return;
                  setState(() {
                    final nights = d.checkOut.difference(d.checkIn).inDays;
                    d.date = v;
                    d.checkIn = v;
                    d.checkOut = v.add(Duration(days: nights < 1 ? 3 : nights));
                    d.transferDate = v;
                  });
                },
              ),
              const ThinDivider(),
              FieldRow(
                icon: Icons.person_outline_rounded,
                label: 'Путешественники',
                value: '${d.travelers.first.fullName.isEmpty ? 'Не указан' : d.travelers.first.fullName}'
                    ', ${Fmt.people(d.travelers.length)}',
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TravelersScreen(draft: d)));
                  setState(() {});
                },
              ),
            ]),
          ),
        ],
      );
}

// ---------------- Кто едет ----------------

class TravelersScreen extends StatefulWidget {
  const TravelersScreen({super.key, required this.draft});
  final OrderDraft draft;

  @override
  State<TravelersScreen> createState() => _TravelersScreenState();
}

class _TravelersScreenState extends State<TravelersScreen> {
  late final List<TravelerDraft> list = [
    for (final t in widget.draft.travelers) TravelerDraft(firstName: t.firstName, lastName: t.lastName)
  ];
  bool tried = false;

  @override
  Widget build(BuildContext context) => _WizardScaffold(
        title: 'Маршрут',
        bottom: BottomAction(children: [
          FilledButton(
            onPressed: () {
              if (list.any((t) => !t.isValid)) {
                setState(() => tried = true);
                return;
              }
              widget.draft.travelers = list;
              Navigator.pop(context);
            },
            child: const Text('Сохранить участников'),
          ),
        ]),
        children: [
          const ScreenTitle('Кто едет?', subtitle: 'Добавьте участников поездки'),
          const SizedBox(height: 16),
          for (var i = 0; i < list.length; i++) ...[
            _TravelerCard(
              key: ObjectKey(list[i]),
              index: i,
              traveler: list[i],
              showErrors: tried,
              onRemove: list.length > 1 ? () => setState(() => list.removeAt(i)) : null,
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => list.add(TravelerDraft())),
            icon: const Icon(Icons.person_add_alt_outlined, size: 20),
            label: const Text('Добавить путешественника'),
          ),
          const SizedBox(height: 14),
          const InfoNote('В заказе должен быть хотя бы один участник.'),
        ],
      );
}

class _TravelerCard extends StatelessWidget {
  const _TravelerCard({super.key, required this.index, required this.traveler, required this.showErrors, this.onRemove});

  final int index;
  final TravelerDraft traveler;
  final bool showErrors;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Glass(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.person_outline_rounded, size: 21, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text('Путешественник ${index + 1}', style: const TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
                const SizedBox(width: 8),
                if (index == 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.navSelected, borderRadius: BorderRadius.circular(8)),
                    child: const Text('Основной',
                        style: TextStyle(fontSize: 10.5, color: AppColors.primary, fontWeight: FontWeight.w600, fontVariations: wght600)),
                  ),
                const Spacer(),
                if (onRemove != null)
                  GestureDetector(
                    onTap: onRemove,
                    child: const Icon(Icons.close_rounded, size: 20, color: AppColors.muted),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _LabeledInput(
              label: 'Имя',
              initial: traveler.firstName,
              error: showErrors && traveler.firstName.trim().isEmpty ? 'Укажите имя' : null,
              onChanged: (v) => traveler.firstName = v,
            ),
            const SizedBox(height: 10),
            _LabeledInput(
              label: 'Фамилия',
              initial: traveler.lastName,
              error: showErrors && traveler.lastName.trim().isEmpty ? 'Укажите фамилию' : null,
              onChanged: (v) => traveler.lastName = v,
            ),
          ],
        ),
      );
}

class _LabeledInput extends StatelessWidget {
  const _LabeledInput({required this.label, required this.initial, required this.onChanged, this.error});
  final String label;
  final String initial;
  final String? error;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ),
          TextFormField(
            initialValue: initial,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontVariations: wght600),
            decoration: InputDecoration(errorText: error),
            onChanged: onChanged,
          ),
        ],
      );
}

// ---------------- Шаг 2: проживание ----------------

class StayScreen extends StatefulWidget {
  const StayScreen({super.key, required this.draft});
  final OrderDraft draft;

  @override
  State<StayScreen> createState() => _StayScreenState();
}

class _StayScreenState extends State<StayScreen> {
  OrderDraft get d => widget.draft;

  @override
  Widget build(BuildContext context) {
    final nights = d.checkOut.difference(d.checkIn).inDays;
    final travelers = d.travelers.length;
    return _WizardScaffold(
      title: 'Собрать поездку',
      step: 2,
      bottom: BottomAction(children: [
        FilledButton(
          onPressed: () {
            if (!d.checkOut.isAfter(d.date)) {
              showSnack(context, 'Выезд из гостиницы должен быть позже даты вылета');
              return;
            }
            Navigator.of(context).push(MaterialPageRoute(builder: (_) => ServicesScreen(draft: d)));
          },
          child: const Text('К услугам'),
        ),
      ]),
      children: [
        const ScreenTitle('Проживание'),
        const SizedBox(height: 14),
        Row(
          children: [
            CityPhoto(city: cityFor(d.city), height: 74, width: 128, radius: 16, banner: true),
            const SizedBox(width: 16),
            Expanded(
              child: Text(d.city, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.3)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Glass(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              GlassCell(
                onTap: () async {
                  final v = await editText(context, title: 'Город проживания', initial: d.city, suggestions: _citySuggestions);
                  if (v != null && v.trim().isNotEmpty) setState(() => d.hotelCity = v.trim());
                },
                child: FieldRow(icon: Icons.place_outlined, label: 'Город', value: d.city, dense: true, onTap: null, chevron: false,
                    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted)),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: GlassCell(
                    onTap: () async {
                      final v = await pickDate(context, title: 'Дата заезда', subtitle: 'Когда заселяетесь', initial: d.checkIn);
                      if (v == null) return;
                      setState(() {
                        d.checkIn = v;
                        if (!d.checkOut.isAfter(v)) d.checkOut = v.add(const Duration(days: 1));
                      });
                    },
                    child: FieldRow(icon: Icons.calendar_today_outlined, label: 'Заезд', value: Fmt.short(d.checkIn), dense: true,
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GlassCell(
                    onTap: () async {
                      final v = await pickDate(context,
                          title: 'Дата выезда',
                          subtitle: 'Не раньше следующего дня после заезда',
                          initial: d.checkOut,
                          first: d.checkIn.add(const Duration(days: 1)));
                      if (v != null) setState(() => d.checkOut = v);
                    },
                    child: FieldRow(icon: Icons.calendar_today_outlined, label: 'Выезд', value: Fmt.short(d.checkOut), dense: true,
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20)),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              GlassCell(
                child: Row(children: [
                  const Icon(Icons.bed_outlined, size: 21, color: AppColors.textSecondary),
                  const SizedBox(width: 12),
                  Text('${Fmt.nights(nights)}, $travelers ${travelers == 1 ? 'путешественник' : 'путешественника'}',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, fontVariations: wght600)),
                ]),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const InfoNote('Выезд из гостиницы не включает обратный перелёт.'),
        const SizedBox(height: 18),
        const Text('Демонстрационный заказ', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ],
    );
  }
}

// ---------------- Шаг 3: услуги ----------------

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key, required this.draft});
  final OrderDraft draft;

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  OrderDraft get d => widget.draft;
  DateTime get insFrom => d.insuranceFrom ?? d.date;
  DateTime get insTo => d.insuranceTo ?? d.checkOut;

  Widget _chev() => const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20);

  @override
  Widget build(BuildContext context) => _WizardScaffold(
        title: 'Собрать поездку',
        step: 3,
        bottom: BottomAction(children: [
          FilledButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReviewScreen(draft: d))),
            child: const Stack(
              alignment: Alignment.center,
              children: [
                Text('Проверить поездку'),
                Align(alignment: Alignment.centerRight, child: Icon(Icons.arrow_forward_rounded, size: 20)),
              ],
            ),
          ),
        ]),
        children: [
          const ScreenTitle('Услуги в поездке'),
          const SizedBox(height: 14),
          Glass(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 2, 4, 10),
                  child: Row(children: [
                    Icon(Icons.shield_outlined, color: AppColors.textSecondary, size: 21),
                    SizedBox(width: 10),
                    Text('Страховка', style: TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
                  ]),
                ),
                SegmentedPill<String>(
                  items: const [('BASIC', 'Базовая'), ('EXTENDED', 'Расширенная')],
                  value: d.plan,
                  onChanged: (v) => setState(() => d.plan = v),
                  height: 36,
                ),
                const SizedBox(height: 8),
                GlassCell(
                  onTap: _editInsurancePeriod,
                  child: FieldRow(icon: Icons.calendar_today_outlined, label: 'Период', value: Fmt.range(insFrom, insTo), dense: true, trailing: _chev()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Glass(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 2, 4, 10),
                  child: Row(children: [
                    Icon(Icons.directions_car_outlined, color: AppColors.textSecondary, size: 22),
                    SizedBox(width: 10),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Трансфер', style: TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
                      Text('Входит в этот заказ', style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ]),
                  ]),
                ),
                GlassCell(
                  onTap: () async {
                    final v = await editText(context,
                        title: 'Откуда забрать',
                        initial: d.pickup,
                        suggestions: ['Шереметьево, терминал B', 'Домодедово', 'Внуково', 'Аэропорт ${d.to}']);
                    if (v != null && v.trim().isNotEmpty) setState(() => d.pickup = v.trim());
                  },
                  child: FieldRow(icon: Icons.place_outlined, label: 'Откуда забрать', value: d.pickup, dense: true, trailing: _chev()),
                ),
                const SizedBox(height: 8),
                GlassCell(
                  onTap: () async {
                    final v = await editText(context, title: 'Куда отвезти', initial: d.dropoff, suggestions: ['Отель', '${d.city}, центр']);
                    if (v != null && v.trim().isNotEmpty) setState(() => d.dropoff = v.trim());
                  },
                  child: FieldRow(icon: Icons.outlined_flag_rounded, label: 'Куда отвезти', value: d.dropoff, dense: true, trailing: _chev()),
                ),
                const SizedBox(height: 8),
                GlassCell(
                  child: Row(children: [
                    Expanded(
                      child: FieldRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Дата',
                        value: Fmt.dayMonth(d.transferDate),
                        dense: true,
                        chevron: false,
                        onTap: () async {
                          final v = await pickDate(context, title: 'Дата трансфера', subtitle: 'Когда подать машину', initial: d.transferDate);
                          if (v != null) setState(() => d.transferDate = v);
                        },
                      ),
                    ),
                    Expanded(
                      child: FieldRow(
                        icon: Icons.schedule_rounded,
                        label: 'Время',
                        value: '${Fmt.two(d.transferHour)}:${Fmt.two(d.transferMinute)}',
                        dense: true,
                        chevron: false,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(hour: d.transferHour, minute: d.transferMinute),
                            builder: (ctx, child) => MediaQuery(
                              data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
                              child: child!,
                            ),
                          );
                          if (t != null) {
                            setState(() {
                              d.transferHour = t.hour;
                              d.transferMinute = t.minute;
                            });
                          }
                        },
                      ),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
                  child: Text('Время местное, ${d.city}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                ),
              ],
            ),
          ),
        ],
      );

  Future<void> _editInsurancePeriod() async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFFEEF2FA),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Glass(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(children: [
                FieldRow(
                    icon: Icons.flight_takeoff_rounded,
                    label: 'С вылета до выезда из гостиницы',
                    value: 'По поездке',
                    onTap: () => Navigator.pop(ctx, 'trip')),
                const ThinDivider(),
                FieldRow(
                    icon: Icons.edit_calendar_outlined,
                    label: 'Свой период',
                    value: 'Выбрать даты',
                    onTap: () => Navigator.pop(ctx, 'custom')),
              ]),
            ),
          ]),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'trip') {
      setState(() {
        d.insuranceFrom = null;
        d.insuranceTo = null;
      });
      return;
    }
    final from = await pickDate(context, title: 'Начало страховки', subtitle: 'С какого дня', initial: insFrom);
    if (from == null || !mounted) return;
    final to = await pickDate(context,
        title: 'Конец страховки',
        subtitle: 'Позже начала',
        initial: insTo.isAfter(from) ? insTo : from.add(const Duration(days: 1)),
        first: from.add(const Duration(days: 1)));
    if (to == null) return;
    setState(() {
      d.insuranceFrom = from;
      d.insuranceTo = to;
    });
  }
}

// ---------------- Шаг 4: проверка ----------------

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.draft});
  final OrderDraft draft;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  OrderDraft get d => widget.draft;
  bool sending = false;
  String? error;
  bool networkError = false;

  @override
  Widget build(BuildContext context) {
    final validation = d.validate();
    final insFrom = d.insuranceFrom ?? d.date;
    final insTo = d.insuranceTo ?? d.checkOut;
    final nights = d.checkOut.difference(d.checkIn).inDays;
    return _WizardScaffold(
      title: 'Собрать поездку',
      step: 4,
      bottom: BottomAction(children: [
        FilledButton(
          onPressed: sending || validation != null ? null : _submit,
          child: sending
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.4))
              : const Text('Оформить поездку'),
        ),
      ]),
      children: [
        const ScreenTitle('Проверим поездку'),
        const SizedBox(height: 14),
        RouteCard(
          from: d.from,
          to: d.to,
          subtitle: '${Fmt.full(d.date)}, В одну сторону',
          action: Align(alignment: Alignment.topRight, child: EditLink(onTap: () => _popTo(1))),
        ),
        const SizedBox(height: 12),
        Glass(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            children: [
              _ReviewRow(
                icon: Icons.person_outline_rounded,
                title: 'Путешественники',
                lines: [d.travelers.map((t) => t.fullName).join(', ')],
                onEdit: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => TravelersScreen(draft: d)));
                  setState(() {});
                },
              ),
              const ThinDivider(indent: 52),
              _ReviewRow(
                icon: Icons.bed_outlined,
                title: 'Проживание',
                lines: ['${d.city}, ${Fmt.range(d.checkIn, d.checkOut)}', Fmt.nights(nights)],
                onEdit: () => _popTo(2),
              ),
              const ThinDivider(indent: 52),
              _ReviewRow(
                icon: Icons.shield_outlined,
                title: 'Страховка',
                lines: ['${d.plan == 'EXTENDED' ? 'Расширенная' : 'Базовая'}, ${Fmt.range(insFrom, insTo)}'],
                onEdit: () => _popTo(3),
              ),
              const ThinDivider(indent: 52),
              _ReviewRow(
                icon: Icons.directions_car_outlined,
                title: 'Трансфер',
                lines: [
                  '${d.pickup} → ${d.dropoff}',
                  '${Fmt.dayMonth(d.transferDate)} в ${Fmt.two(d.transferHour)}:${Fmt.two(d.transferMinute)}, ${d.city}',
                ],
                onEdit: () => _popTo(3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (validation != null)
          InfoNote(validation, color: AppColors.warning, icon: Icons.warning_amber_rounded)
        else
          const InfoNote('Демо: без оплаты и реальных бронирований'),
        if (error != null) ...[
          const SizedBox(height: 12),
          Glass(
            strong: true,
            padding: const EdgeInsets.all(12),
            child: InfoNote(
              networkError
                  ? '$error. Нажмите «Оформить поездку» ещё раз — повтор безопасен, второй заказ не создастся.'
                  : error!,
              color: AppColors.danger,
              icon: networkError ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
            ),
          ),
        ],
      ],
    );
  }

  /// Вернуться к шагу мастера: 1 — маршрут, 2 — проживание, 3 — услуги.
  void _popTo(int step) {
    var pops = 4 - step;
    Navigator.of(context).popUntil((_) => pops-- <= 0);
  }

  Future<void> _submit() async {
    final state = AppScope.read(context);
    final body = d.toJson();
    final key = d.idempotencyKeyFor(body);
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final result = await state.api.createOrder(body, key);
      state.ordersChanged();
      if (!mounted) return;
      final nav = Navigator.of(context);
      if (result.replayed) showSnack(context, 'Этот заказ уже был оформлен — открываем его, второй не создан');
      nav.popUntil((r) => r.isFirst);
      nav.push(MaterialPageRoute(builder: (_) => OrderScreen(orderId: result.order.id, initial: result.order)));
    } on ApiException catch (e) {
      setState(() {
        error = e.toString();
        networkError = e.isNetwork;
      });
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.icon, required this.title, required this.lines, required this.onEdit});
  final IconData icon;
  final String title;
  final List<String> lines;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            IconTile(icon, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 14.5)),
                  const SizedBox(height: 2),
                  for (final l in lines) Text(l, style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.3)),
                ],
              ),
            ),
            EditLink(onTap: onEdit),
          ],
        ),
      );
}
