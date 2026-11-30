import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/models.dart';
import '../api/order_draft.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_screen.dart';
import 'reservations_screen.dart';

/// Демо-сценарии: всё, что умеет админ-API имитаторов (contracts/supplier.md §8)
/// и сценарии показа из docs/demo.md.
class DebugScreen extends StatefulWidget {
  const DebugScreen({super.key});

  @override
  State<DebugScreen> createState() => _DebugScreenState();
}

typedef _Rules = List<(Supplier, BehaviorRule)>;

class _Scenario {
  const _Scenario(this.title, this.subtitle, this.icon, this.rules);
  final String title;
  final String subtitle;
  final IconData icon;
  final _Rules Function() rules;
}

BehaviorRule _r(String op, String mode, {int delay = 0, int? times = 1}) =>
    BehaviorRule(operation: op, mode: mode, delayMs: delay, times: times);

final _scenarios = <_Scenario>[
  _Scenario('Успешный заказ', 'Все поставщики работают, итог «Поездка подтверждена»', Icons.check_circle_outline_rounded,
      () => []),
  _Scenario('Медленные поставщики', 'Резерв у всех 3 с: видно «Резервируем…»', Icons.hourglass_bottom_rounded,
      () => [for (final s in Supplier.values) (s, _r('reserve', 'DELAY', delay: 3000))]),
  _Scenario('Отказ гостиницы', 'Нет мест в гостинице, остальное отменяется', Icons.bed_outlined,
      () => [(Supplier.hotel, _r('reserve', 'REJECT'))]),
  _Scenario('Отказ авиакомпании', 'Нет мест на рейсе, остальное отменяется', Icons.flight_outlined,
      () => [(Supplier.airline, _r('reserve', 'REJECT'))]),
  _Scenario('Отказ страховки', 'Страховая отказывает в резерве', Icons.shield_outlined,
      () => [(Supplier.insurance, _r('reserve', 'REJECT'))]),
  _Scenario('Отказ трансфера', 'Служба трансфера отказывает в резерве', Icons.directions_car_outlined,
      () => [(Supplier.transfer, _r('reserve', 'REJECT'))]),
  _Scenario('Срыв подтверждения', 'Все зарезервировано, страховка не подтверждает', Icons.gpp_bad_outlined,
      () => [(Supplier.insurance, _r('confirm', 'REJECT'))]),
  _Scenario('Отмена в процессе', 'Отказ гостиницы, остальные отменяются медленно: видно «Отмена в процессе»',
      Icons.autorenew_rounded,
      () => [
            (Supplier.hotel, _r('reserve', 'REJECT')),
            // Меньше таймаута чтения оркестратора (5 с), иначе это таймаут и мгновенный повтор.
            for (final s in [Supplier.airline, Supplier.insurance, Supplier.transfer])
              (s, _r('cancel', 'DELAY', delay: 4500, times: null)),
          ]),
  _Scenario('Таймаут после успеха', 'Авиакомпания бронирует, но молчит — повтор без дубля', Icons.timer_outlined,
      () => [(Supplier.airline, _r('reserve', 'TIMEOUT_AFTER_SUCCESS'))]),
  _Scenario('Уточняем результат', 'Авиакомпания не отвечает: «Уточняем результат» до дедлайна (~1,5 мин), затем отмена',
      Icons.help_outline_rounded,
      () => [
            (Supplier.airline, _r('reserve', 'TIMEOUT_AFTER_SUCCESS', times: null)),
            (Supplier.airline, _r('getStatus', 'ERROR', times: null)),
          ]),
  _Scenario('Сбой поставщика (500)', 'Трансфер дважды отвечает ошибкой, потом всё проходит', Icons.error_outline_rounded,
      () => [(Supplier.transfer, _r('reserve', 'ERROR', times: 2))]),
  _Scenario('Падение имитатора', 'Процесс гостиницы падает на запросе и перезапускается', Icons.power_off_outlined,
      () => [(Supplier.hotel, _r('reserve', 'CRASH'))]),
  _Scenario('Ручное вмешательство', 'Отказ гостиницы, отмена перелёта не проходит', Icons.support_agent_rounded,
      () => [
            (Supplier.hotel, _r('reserve', 'REJECT')),
            (Supplier.airline, _r('cancel', 'ERROR', times: null)),
          ]),
];

// Справочники для конструктора — те же значения, что в simulators/behavior.py.
const _operations = [('reserve', 'Бронь'), ('confirm', 'Подтверждение'), ('cancel', 'Отмена'), ('getStatus', 'Статус'), ('*', 'Все')];
const _modes = [
  ('OK', 'Норма'),
  ('REJECT', 'Отказ'),
  ('DELAY', 'Задержка'),
  ('TIMEOUT_AFTER_SUCCESS', 'Таймаут после успеха'),
  ('ERROR', 'Ошибка 500'),
  ('CRASH', 'Падение'),
  ('DUPLICATE', 'Дубль'),
];

class _DebugScreenState extends State<DebugScreen> {
  final rules = <Supplier, List<BehaviorRule>?>{};
  final reservations = <Supplier, List<SupplierReservation>?>{};
  bool busy = false;
  String? message;
  bool messageError = false;

  // Конструктор.
  Supplier cSupplier = Supplier.hotel;
  String cOperation = 'reserve';
  String cMode = 'REJECT';
  int cDelay = 3000;
  int? cTimes = 1;

  // Идемпотентность.
  List<(bool, String)>? idemResults;
  String? idemOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  AppState get state => AppScope.read(context);

  Future<void> _refresh() async {
    await Future.wait(Supplier.values.map((s) async {
      final api = state.simulator(s);
      try {
        rules[s] = await api.behavior();
        reservations[s] = await api.reservations();
      } catch (_) {
        rules[s] = null;
        reservations[s] = null;
      }
    }));
    if (mounted) setState(() {});
  }

  Future<void> _run(Future<String> Function() action) async {
    setState(() => busy = true);
    try {
      message = await action();
      messageError = false;
    } on ApiException catch (e) {
      message = 'Не удалось: $e. Проверьте, что имитаторы запущены (порты 8101–8104).';
      messageError = true;
    } finally {
      busy = false;
      await _refresh();
    }
  }

  Future<void> _resetAll() async {
    for (final s in Supplier.values) {
      await state.simulator(s).resetSimulator();
    }
  }

  void _apply(_Scenario sc) => _run(() async {
        await _resetAll();
        for (final (s, rule) in sc.rules()) {
          await state.simulator(s).setBehavior(rule);
        }
        return 'Сценарий «${sc.title}» включён. Оформите новую поездку.';
      });

  /// Те же проверки, что у BehaviorRule на бэкенде.
  String? get _constructorError {
    if (cMode == 'DUPLICATE' && cOperation != 'reserve') return 'Дубль поддерживается только для брони';
    if (cMode == 'REJECT' && cOperation != 'reserve' && cOperation != 'confirm') {
      return 'Отказ поддерживается только для брони и подтверждения';
    }
    return null;
  }

  void _applyConstructor() => _run(() async {
        final rule = BehaviorRule(
            operation: cOperation, mode: cMode, delayMs: cMode == 'DELAY' ? cDelay : 0, times: cTimes);
        await state.simulator(cSupplier).setBehavior(rule);
        return 'Правило для «${cSupplier.title}» применено.';
      });

  /// Сценарий idempotency из docs/demo.md.
  Future<void> _checkIdempotency() async {
    setState(() {
      busy = true;
      idemResults = null;
      idemOrderId = null;
    });
    final results = <(bool, String)>[];
    try {
      await _resetAll();
      final api = state.api;
      final draft = OrderDraft()..from = 'Казань'..to = 'Москва';
      final body = draft.toJson();
      final key = draft.idempotencyKeyFor(body);
      final first = await api.createOrder(body, key);
      results.add((!first.replayed, 'Первый запрос создал заказ ${first.order.shortId}'));
      final second = await api.createOrder(body, key);
      results.add((second.order.id == first.order.id && second.replayed,
          'Повтор с тем же ключом вернул ${second.order.id == first.order.id ? 'тот же заказ' : 'ДРУГОЙ заказ'}, '
              'Idempotent-Replayed: ${second.replayed}'));
      try {
        await api.createOrder({...body, 'to': 'Сочи'}, key);
        results.add((false, 'Тот же ключ с другой поездкой: заказ создался, а не должен'));
      } on ApiException catch (e) {
        results.add((e.code == 'IDEMPOTENCY_KEY_REUSED', 'Тот же ключ с другой поездкой: ${e.status} ${e.code}'));
      }
      idemOrderId = first.order.id;
      state.ordersChanged();
    } on ApiException catch (e) {
      results.add((false, 'Ошибка: $e'));
    }
    if (!mounted) return;
    setState(() {
      busy = false;
      idemResults = results;
    });
    await _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: AppBackground(
          child: Column(
            children: [
              const TopBar(title: 'Демо-сценарии'),
              Expanded(
                child: Stack(
                  children: [
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                        children: [
                          const ScreenTitle('Сбои поставщиков', subtitle: 'Имитаторы на портах 8101–8104 того же хоста'),
                          if (!AppScope.of(context).simulatorsAvailable) ...[
                            const SizedBox(height: 12),
                            const Glass(
                              strong: true,
                              padding: EdgeInsets.all(12),
                              child: InfoNote(
                                'Сбои включаются только на локальном стенде (docker compose). '
                                'В облаке управление имитаторами закрыто — обычные заказы работают.',
                                color: AppColors.warning,
                                icon: Icons.info_outline_rounded,
                              ),
                            ),
                          ],
                          if (message != null) ...[
                            const SizedBox(height: 12),
                            Glass(
                              strong: true,
                              padding: const EdgeInsets.all(12),
                              child: InfoNote(message!,
                                  color: messageError ? AppColors.danger : AppColors.primary,
                                  icon: messageError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded),
                            ),
                          ],
                          const SizedBox(height: 18),
                          const SectionTitle('Готовые сценарии'),
                          const SizedBox(height: 4),
                          const Text('Перед сценарием все имитаторы сбрасываются',
                              style: TextStyle(fontSize: 12, color: AppColors.muted)),
                          const SizedBox(height: 10),
                          Glass(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            child: Column(children: [
                              for (var i = 0; i < _scenarios.length; i++) ...[
                                if (i > 0) const ThinDivider(),
                                FieldRow(
                                  icon: _scenarios[i].icon,
                                  label: _scenarios[i].subtitle,
                                  value: _scenarios[i].title,
                                  onTap: busy ? null : () => _apply(_scenarios[i]),
                                ),
                              ],
                            ]),
                          ),
                          const SizedBox(height: 22),
                          const SectionTitle('Свой сбой'),
                          const SizedBox(height: 10),
                          _constructor(),
                          const SizedBox(height: 22),
                          const SectionTitle('Проверки'),
                          const SizedBox(height: 10),
                          _idempotencyCard(),
                          const SizedBox(height: 12),
                          _restartCard(),
                          const SizedBox(height: 22),
                          Row(children: [
                            const Expanded(child: SectionTitle('Имитаторы сейчас')),
                            TextButton(
                              onPressed: busy ? null : () => _run(() async {
                                    await _resetAll();
                                    return 'Все имитаторы сброшены: брони удалены, правила сняты.';
                                  }),
                              child: const Text('Сбросить всё'),
                            ),
                          ]),
                          const SizedBox(height: 4),
                          Glass(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                            child: Column(children: [
                              for (var i = 0; i < Supplier.values.length; i++) ...[
                                if (i > 0) const ThinDivider(),
                                _simulatorRow(Supplier.values[i]),
                              ],
                            ]),
                          ),
                        ],
                      ),
                    ),
                    if (busy) const Center(child: CircularProgressIndicator()),
                  ],
                ),
              ),
            ],
          ),
        ),
      );

  Widget _chips<T>(List<(T, String)> items, T value, ValueChanged<T> onChanged) => Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final (v, label) in items)
            ChoiceChip(
              label: Text(label),
              selected: v == value,
              showCheckmark: false,
              onSelected: (_) => onChanged(v),
              selectedColor: AppColors.segment,
              backgroundColor: AppColors.glassStrong,
              side: const BorderSide(color: AppColors.glassBorder),
              shape: const StadiumBorder(),
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontVariations: wght600,
                color: v == value ? Colors.white : AppColors.textSecondary,
              ),
              visualDensity: VisualDensity.compact,
            ),
        ],
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6, left: 2),
        child: Text(t, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      );

  Widget _constructor() {
    final error = _constructorError;
    return Glass(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('Поставщик'),
          _chips([for (final s in Supplier.values) (s, s.title)], cSupplier, (v) => setState(() => cSupplier = v)),
          _label('Операция'),
          _chips(_operations, cOperation, (v) => setState(() => cOperation = v)),
          _label('Что происходит'),
          _chips(_modes, cMode, (v) => setState(() => cMode = v)),
          if (cMode == 'DELAY') ...[
            _label('Задержка'),
            Row(children: [
              Expanded(
                child: Slider(
                  value: cDelay.toDouble(),
                  min: 500,
                  max: 20000,
                  divisions: 39,
                  activeColor: AppColors.primary,
                  onChanged: (v) => setState(() => cDelay = v.round()),
                ),
              ),
              SizedBox(
                width: 56,
                child: Text('${(cDelay / 1000).toStringAsFixed(1)} с',
                    textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700)),
              ),
            ]),
          ],
          _label('Сколько раз'),
          _chips<int?>(const [(1, '1 раз'), (2, '2 раза'), (3, '3 раза'), (null, 'До сброса')], cTimes,
              (v) => setState(() => cTimes = v)),
          const SizedBox(height: 10),
          Text(_modeHint(cMode), style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35)),
          if (error != null) ...[
            const SizedBox(height: 8),
            InfoNote(error, color: AppColors.warning, icon: Icons.warning_amber_rounded),
          ],
          const SizedBox(height: 14),
          FilledButton(onPressed: busy || error != null ? null : _applyConstructor, child: const Text('Применить')),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => _run(() async {
                      await state.simulator(cSupplier).clearBehavior();
                      return 'Правила «${cSupplier.title}» сняты, брони сохранены.';
                    }),
            child: Text('Снять правила: ${cSupplier.title}'),
          ),
        ],
      ),
    );
  }

  String _modeHint(String mode) => switch (mode) {
        'OK' => 'Нормальная работа.',
        'REJECT' => 'Бронь: отказ «Нет свободных мест». Подтверждение: бронь отменяется, ответ 409.',
        'DELAY' => 'Ждёт указанное время, затем выполняет операцию. Больше 5 с — для оркестратора это таймаут, он повторит запрос.',
        'TIMEOUT_AFTER_SUCCESS' => 'Выполняет операцию, но не отвечает дольше таймаута оркестратора.',
        'ERROR' => 'Отвечает 500 и операцию не выполняет.',
        'CRASH' => 'Процесс имитатора падает на запросе и перезапускается; состояние сохраняется.',
        'DUPLICATE' => 'Нарушает идемпотентность: каждый резерв создаёт новую бронь. Оркестратор должен заметить аномалию.',
        _ => '',
      };

  Widget _idempotencyCard() => Glass(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(children: [
              Icon(Icons.repeat_rounded, color: AppColors.textSecondary, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text('Повторный запрос → один заказ',
                    style: TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
              ),
            ]),
            const Padding(
              padding: EdgeInsets.only(left: 32, top: 2),
              child: Text('Отправляет заказ дважды с одним Idempotency-Key, затем тот же ключ с другой поездкой',
                  style: TextStyle(fontSize: 12, color: AppColors.muted)),
            ),
            if (idemResults != null) ...[
              const SizedBox(height: 10),
              for (final (ok, text) in idemResults!)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: InfoNote(text,
                      color: ok ? AppColors.success : AppColors.danger,
                      icon: ok ? Icons.check_circle_rounded : Icons.cancel_rounded),
                ),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: FilledButton(onPressed: busy ? null : _checkIdempotency, child: const Text('Проверить'))),
              if (idemOrderId != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => OrderScreen(orderId: idemOrderId!))),
                    child: const Text('Открыть заказ'),
                  ),
                ),
              ],
            ]),
          ],
        ),
      );

  Widget _restartCard() {
    const commands = 'docker compose kill orchestrator worker && docker compose up -d orchestrator worker';
    return Glass(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.restart_alt_rounded, color: AppColors.textSecondary, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text('Перезапуск посреди заказа',
                  style: TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(left: 32, top: 2, bottom: 10),
            child: Text(
                'Включите «Медленные поставщики», оформите поездку и, пока идёт «Резервируем…», выполните в папке бэкенда команду ниже. '
                'Заказ доведёт до конца новый воркер, дублей броней не будет.',
                style: TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35)),
          ),
          GlassCell(
            onTap: () {
              Clipboard.setData(const ClipboardData(text: commands));
              showSnack(context, 'Команда скопирована');
            },
            child: const Row(children: [
              Expanded(
                child: Text(commands, style: TextStyle(fontSize: 11.5, fontFamily: 'Menlo', color: AppColors.textSecondary)),
              ),
              SizedBox(width: 8),
              Icon(Icons.copy_rounded, size: 16, color: AppColors.muted),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _simulatorRow(Supplier s) {
    final list = reservations[s];
    final r = rules[s];
    final active = (r ?? []).where((x) => x.times != 0 && x.mode != 'OK').toList();
    final text = r == null
        ? 'Недоступен'
        : active.isEmpty
            ? 'Работает нормально'
            : active.map(_ruleText).join('\n');
    return FieldRow(
      icon: s.icon,
      label: '${s.title}, порт ${s.simulatorPort}',
      value: text,
      onTap: list == null
          ? null
          : () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReservationsScreen(supplier: s)));
              _refresh();
            },
      trailing: list == null
          ? const Icon(Icons.cloud_off_rounded, color: AppColors.danger, size: 18)
          : Text('броней: ${list.length}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    );
  }

  String _ruleText(BehaviorRule r) {
    final op = _operations.firstWhere((e) => e.$1 == r.operation, orElse: () => (r.operation, r.operation)).$2;
    final mode = _modes.firstWhere((e) => e.$1 == r.mode, orElse: () => (r.mode, r.mode)).$2;
    final delay = r.delayMs > 0 ? ' ${(r.delayMs / 1000).toStringAsFixed(1)} с' : '';
    final times = r.times == null ? ', до сброса' : ', ещё ${r.times}';
    return '$op: $mode$delay$times';
  }
}
