import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/models.dart';
import '../api/order_draft.dart';
import '../format.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'history_screen.dart';
import 'reservations_screen.dart';
import 'status_texts.dart';
import 'wizard.dart';

/// «Ваша поездка»: единый статус заказа и состояние четырёх услуг.
/// Пока заказ не в финальном статусе, опрашиваем сервер раз в секунду.
class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key, required this.orderId, this.initial});
  final String orderId;
  final Order? initial;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  late Order? order = widget.initial;
  ApiException? error;
  DateTime? lastUpdate;
  Timer? timer;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (order?.status.isTerminal != true || error != null) _load();
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (loading) return;
    loading = true;
    try {
      final o = await AppScope.read(context).api.order(widget.orderId);
      if (!mounted) return;
      final becameTerminal = order != null && !order!.status.isTerminal && o.status.isTerminal;
      setState(() {
        order = o;
        error = null;
        lastUpdate = DateTime.now();
      });
      if (becameTerminal) AppScope.read(context).ordersChanged();
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      loading = false;
    }
  }

  void _copyId() {
    Clipboard.setData(ClipboardData(text: widget.orderId));
    showSnack(context, 'Номер заказа скопирован');
  }

  void _toTrips() {
    Navigator.of(context).popUntil((r) => r.isFirst);
    MainShell.selectTab(context, 1);
  }

  void _history() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => HistoryScreen(orderId: widget.orderId)));

  @override
  Widget build(BuildContext context) {
    final o = order;
    final offline = error?.isNetwork == true;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: Column(
          children: [
            TopBar(
              title: 'Ваша поездка',
              trailing: GestureDetector(
                onTap: _copyId,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('Заказ ${widget.orderId.substring(0, 8)}…',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  const SizedBox(width: 6),
                  const Icon(Icons.copy_rounded, size: 16, color: AppColors.textSecondary),
                ]),
              ),
            ),
            Expanded(
              child: o == null
                  ? _NoOrder(error: error, onRetry: _load)
                  : RefreshIndicator(onRefresh: _load, child: _content(o, offline)),
            ),
            if (o != null) BottomAction(caption: _caption(o, offline), children: _actions(o)),
          ],
        ),
      ),
    );
  }

  Widget _content(Order o, bool offline) {
    final confirmed = o.status == OrderStatus.confirmed && !offline;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
      children: [
        if (confirmed) ...[
          _ConfirmedHeader(order: o),
          const SizedBox(height: 16),
          RouteCard(
            from: o.from,
            to: o.to,
            big: true,
            extra: Column(children: [
              _InfoLine(Icons.calendar_today_outlined, Fmt.full(o.date)),
              _InfoLine(Icons.person_outline_rounded,
                  o.travelers.map((t) => '${t['firstName']} ${t['lastName']}').join(', ')),
            ]),
          ),
        ] else ...[
          RouteCard(
            from: o.from,
            to: o.to,
            subtitle: o.status == OrderStatus.pending
                ? '${Fmt.dayMonth(o.date)}, ${o.travelers.length} ${o.travelers.length == 1 ? 'путешественник' : 'путешественника'}'
                : Fmt.dayMonth(o.date),
          ),
          const SizedBox(height: 22),
          if (offline) _OfflineHeader(lastUpdate: lastUpdate, onRetry: _load) else _Header(order: o),
        ],
        const SizedBox(height: 16),
        _ServicesCard(order: o, confirmed: confirmed),
        const SizedBox(height: 12),
        if (o.status == OrderStatus.manualIntervention) ...[
          Glass(
            padding: const EdgeInsets.all(14),
            child: IntrinsicHeight(
              child: Row(children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 24),
                const SizedBox(width: 12),
                Container(width: 1, color: AppColors.divider),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Передайте номер заказа команде проекта. Пока не оформляйте эту поездку повторно.',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.35)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (confirmed) ...[
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            onTap: _history,
            child: const Row(children: [
              Icon(Icons.history_rounded, color: AppColors.textSecondary, size: 22),
              SizedBox(width: 12),
              Expanded(child: Text('История оформления', style: TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15))),
              Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          const SizedBox(height: 14),
          const Center(child: Text('Демонстрационный заказ', style: TextStyle(fontSize: 11.5, color: AppColors.muted))),
        ] else ...[
          if (o.status.isTerminal && !offline) ...[
            const InfoNote('Обработка заказа завершена.'),
            const SizedBox(height: 12),
            const ThinDivider(indent: 0),
          ] else
            Text(_footer(o, offline), style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35)),
        ],
      ],
    );
  }

  String _footer(Order o, bool offline) {
    if (offline) return 'Статус обновится, когда связь восстановится. Данные заказа не потеряны.';
    if (o.status == OrderStatus.compensating) return 'Можно уйти с экрана — отмена продолжится.';
    return 'Можно вернуться к поездкам. Оформление продолжится.';
  }

  String? _caption(Order o, bool offline) =>
      !o.status.isTerminal && !offline && o.status == OrderStatus.pending ? 'Статус обновляется автоматически' : null;

  List<Widget> _actions(Order o) {
    switch (o.status) {
      case OrderStatus.cancelled:
        return [
          FilledButton(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => RouteScreen(draft: OrderDraft.fromPayload(o.payload)))),
            child: const Text('Изменить поездку'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _toTrips, child: const Text('К поездкам')),
        ];
      case OrderStatus.manualIntervention:
        return [
          FilledButton.icon(
            onPressed: _copyId,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Скопировать номер заказа'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _toTrips, child: const Text('К поездкам')),
        ];
      case OrderStatus.compensating:
        return [
          FilledButton(onPressed: _toTrips, child: const Text('К поездкам')),
          TextButton(onPressed: _history, child: const Text('История оформления')),
        ];
      default:
        return [FilledButton(onPressed: _toTrips, child: const Text('К поездкам'))];
    }
  }
}

class _ConfirmedHeader extends StatelessWidget {
  const _ConfirmedHeader({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = orderTexts(order);
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Color(0x4039687A), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.4)),
            if (t.message != null) Text(t.message!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          ]),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final t = orderTexts(order);
    final warn = order.status != OrderStatus.pending;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ScreenTitle(t.title),
        if (t.message != null) ...[
          const SizedBox(height: 10),
          InfoNote(t.message!, color: warn ? AppColors.warning : AppColors.primary),
        ],
      ],
    );
  }
}

class _OfflineHeader extends StatelessWidget {
  const _OfflineHeader({required this.lastUpdate, required this.onRetry});
  final DateTime? lastUpdate;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ScreenTitle('Нет связи'),
          const SizedBox(height: 10),
          InfoNote(
            'Показываем состояние на момент обновления'
            '${lastUpdate != null ? ' (${Fmt.time(lastUpdate)})' : ''}. Проверяем соединение…',
            color: AppColors.warning,
            icon: Icons.wifi_off_rounded,
          ),
          TextButton(onPressed: onRetry, child: const Text('Повторить сейчас')),
        ],
      );
}

class _ServicesCard extends StatelessWidget {
  const _ServicesCard({required this.order, required this.confirmed});
  final Order order;
  final bool confirmed;

  @override
  Widget build(BuildContext context) => Glass(
        padding: EdgeInsets.fromLTRB(14, confirmed ? 6 : 14, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!confirmed) ...[
              const SectionTitle('Состояние услуг'),
              const SizedBox(height: 4),
            ],
            for (var i = 0; i < order.steps.length; i++) ...[
              if (i > 0) ThinDivider(indent: confirmed ? 52 : 40),
              _StepTile(order: order, step: order.steps[i], tiles: confirmed || order.status == OrderStatus.pending),
            ],
            if (order.status == OrderStatus.compensating) ...[
              const ThinDivider(indent: 0),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 1.6, color: AppColors.primary)),
                  SizedBox(width: 8),
                  Text('Статус обновляется автоматически', style: TextStyle(fontSize: 12, color: AppColors.muted)),
                ]),
              ),
            ],
          ],
        ),
      );
}

class _StepTile extends StatelessWidget {
  const _StepTile({required this.order, required this.step, required this.tiles});
  final Order order;
  final OrderStep step;
  final bool tiles;

  @override
  Widget build(BuildContext context) {
    final s = step.supplier;
    final pending = order.status == OrderStatus.pending;
    final icon = s?.icon ?? Icons.inventory_2_outlined;
    return InkWell(
      onTap: () => showStepDetails(context, order, step),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (tiles) IconTile(icon, size: 38) else Icon(icon, color: AppColors.textSecondary, size: 24),
              SizedBox(width: tiles ? 12 : 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s?.title ?? step.supplierRaw, style: const TextStyle(fontWeight: FontWeight.w700, fontVariations: wght700, fontSize: 15)),
                    const SizedBox(height: 2),
                    Row(children: [
                      if (pending) ...[_miniStatus(step.status), const SizedBox(width: 5)],
                      Flexible(
                        child: Text(stepSubtitle(order, step),
                            style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.3)),
                      ),
                    ]),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (pending && step.status != StepStatus.confirmed)
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted)
              else
                stepIndicator(step.status),
            ],
          ),
          if (step.status == StepStatus.unknown)
            Container(
              margin: EdgeInsets.only(left: tiles ? 50 : 38, top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.navSelected.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('Ответ задерживается. Проверяем, создана ли бронь.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ),
          if (step.lastError != null && !order.status.isTerminal && step.status != StepStatus.unknown)
            Padding(
              padding: EdgeInsets.only(left: tiles ? 50 : 38, top: 6),
              child: Text('Поставщик не ответил, повторяем запрос (попытка ${step.attempts})',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.warning)),
            ),
        ],
      ),
      ),
    );
  }

  Widget _miniStatus(StepStatus s) {
    if (s.inProgress || s == StepStatus.unknown) {
      return const SizedBox(width: 11, height: 11, child: CircularProgressIndicator(strokeWidth: 1.5, color: AppColors.primary));
    }
    if (s == StepStatus.confirmed || s == StepStatus.reserved) {
      return const Icon(Icons.schedule_rounded, size: 13, color: AppColors.muted);
    }
    return const Icon(Icons.schedule_rounded, size: 13, color: AppColors.muted);
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Icon(icon, size: 17, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary))),
        ]),
      );
}

class _NoOrder extends StatelessWidget {
  const _NoOrder({required this.error, required this.onRetry});
  final ApiException? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(error!.isNetwork ? Icons.wifi_off_rounded : Icons.search_off_rounded, size: 48, color: AppColors.muted),
          const SizedBox(height: 12),
          ScreenTitle(error!.isNetwork ? 'Нет связи' : 'Заказ не найден', size: 24),
          const SizedBox(height: 8),
          Text(error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: const Text('Повторить')),
        ],
      ),
    );
  }
}

/// Технические детали шага (все поля StepResponse) и брони у имитатора поставщика.
void showStepDetails(BuildContext context, Order order, OrderStep step) {
  final s = step.supplier;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFEEF2FA),
    barrierColor: const Color(0x66222B36),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      maxChildSize: 0.92,
      builder: (ctx, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: const Color(0x330B1323), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            IconTile(s?.icon ?? Icons.inventory_2_outlined, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s?.title ?? step.supplierRaw,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontVariations: wght800)),
                Text(stepSubtitle(order, step), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              ]),
            ),
            GlassIconButton(icon: Icons.close_rounded, size: 34, onTap: () => Navigator.pop(ctx)),
          ]),
          const SizedBox(height: 16),
          Glass(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              _Detail('Статус шага', step.status.raw),
              _Detail('Попыток вызова', '${step.attempts}'),
              _Detail('Номер брони', step.reservationId ?? '—', mono: true),
              if (step.pendingOperation != null) _Detail('Неясная операция', step.pendingOperation!),
              if (step.rejectReason != null) _Detail('Причина отказа', step.rejectReason!),
              if (step.lastError != null) _Detail('Последняя ошибка', step.lastError!),
              _Detail('Обновлён', Fmt.dateTime(step.updatedAt), last: true),
            ]),
          ),
          if (s != null) ...[
            const SizedBox(height: 18),
            const SectionTitle('У поставщика'),
            const SizedBox(height: 4),
            const Text('Записи имитатора по этому заказу — у каждого поставщика должна быть одна',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const SizedBox(height: 10),
            _SupplierRecords(order: order, supplier: s),
          ],
        ],
      ),
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value, {this.mono = false, this.last = false});
  final String label;
  final String value;
  final bool mono;
  final bool last;

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 130, child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.muted))),
            Expanded(
              child: SelectableText(value,
                  style: TextStyle(
                      fontSize: mono ? 12 : 13.5,
                      fontFamily: mono ? 'Menlo' : null,
                      fontWeight: FontWeight.w600,
                      fontVariations: wght600)),
            ),
          ]),
        ),
        if (!last) const ThinDivider(indent: 0),
      ]);
}

class _SupplierRecords extends StatelessWidget {
  const _SupplierRecords({required this.order, required this.supplier});
  final Order order;
  final Supplier supplier;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<SupplierReservation>>(
        future: AppScope.read(context).simulator(supplier).reservations(),
        builder: (ctx, snap) {
          if (snap.hasError) {
            return const InfoNote('Имитатор недоступен', color: AppColors.danger, icon: Icons.cloud_off_rounded);
          }
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final mine = snap.data!.where((r) => r.orderId == order.id).toList();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InfoNote(
              mine.length <= 1 ? 'Записей: ${mine.length}, дублей нет' : 'Записей: ${mine.length} — дубль у поставщика!',
              color: mine.length <= 1 ? AppColors.success : AppColors.danger,
              icon: mine.length <= 1 ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
            ),
            if (mine.isNotEmpty) ...[
              const SizedBox(height: 10),
              Glass(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(children: [for (final r in mine) ReservationTile(r)]),
              ),
            ],
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => ReservationsScreen(supplier: supplier))),
              child: Text('Все брони: ${supplier.title}'),
            ),
          ]);
        },
      );
}
