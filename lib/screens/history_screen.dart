import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// «История оформления» — журнал событий заказа (GET /orders/{id}/events).
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<OrderEvent>? events;
  String? error;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    _load();
    timer = Timer.periodic(const Duration(seconds: 2), (_) => _load());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await AppScope.read(context).api.events(widget.orderId);
      if (mounted) {
        setState(() {
          events = list;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: wizardAppBar(context, title: 'История оформления'),
        body: AppBackground(
          child: events == null
              ? Center(child: error == null ? const CircularProgressIndicator() : Text(error!))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                    itemCount: events!.length + (error != null ? 1 : 0),
                    itemBuilder: (_, i) {
                      if (error != null && i == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: InfoNote(error!, color: AppColors.danger, icon: Icons.wifi_off_rounded),
                        );
                      }
                      final e = events![i - (error != null ? 1 : 0)];
                      final isLast = i == events!.length - 1 + (error != null ? 1 : 0);
                      return _EventTile(event: e, isLast: isLast);
                    },
                  ),
                ),
        ),
      );
}

class _EventTile extends StatelessWidget {
  const _EventTile({required this.event, required this.isLast});
  final OrderEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final (title, color) = _describe(event);
    final details = _details(event);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(children: [
              const SizedBox(height: 6),
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              if (!isLast) Expanded(child: Container(width: 2, color: AppColors.divider)),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontVariations: wght600))),
                    Text(Fmt.time(event.createdAt),
                        style: const TextStyle(fontSize: 12, color: AppColors.muted, fontFeatures: [FontFeature.tabularFigures()])),
                  ]),
                  if (details.isNotEmpty)
                    Text(details, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                  Text(event.type, style: const TextStyle(fontSize: 10.5, color: Color(0xFFA5B1BD), fontFamily: 'Menlo')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static (String, Color) _describe(OrderEvent e) => switch (e.type) {
        'ORDER_CREATED' => ('Заказ создан', AppColors.primary),
        'ORDER_STATUS_CHANGED' => ('Статус заказа изменён', AppColors.primary),
        'STEP_RESERVE_STARTED' => ('Начато резервирование', AppColors.muted),
        'STEP_CONFIRM_STARTED' => ('Начато подтверждение', AppColors.muted),
        'STEP_CANCEL_STARTED' => ('Начата отмена', AppColors.muted),
        'STEP_RESERVED' => ('Зарезервировано', AppColors.success),
        'STEP_CONFIRMED' => ('Подтверждено', AppColors.success),
        'STEP_CANCELLED' => ('Отменено', AppColors.muted),
        'STEP_REJECTED' => ('Отказ поставщика', AppColors.warning),
        'STEP_CALL_FAILED' => ('Сбой запроса, повторяем', AppColors.warning),
        'STEP_UNKNOWN' => ('Ответ неясен, уточняем', AppColors.warning),
        'STEP_RESOLVED' => ('Результат уточнён', AppColors.success),
        'STEP_CANCEL_FAILED' => ('Отмена не удалась', AppColors.danger),
        'LEASE_ACQUIRED' => ('Обработчик взял заказ', AppColors.muted),
        'LEASE_LOST' => ('Обработчик потерял заказ', AppColors.warning),
        _ when e.type.startsWith('ANOMALY_') => ('Аномалия у поставщика', AppColors.danger),
        _ => (e.type, AppColors.muted),
      };

  static String _details(OrderEvent e) {
    final d = e.data;
    final parts = <String>[];
    final supplier = Supplier.parse(d['supplier'] as String?);
    if (supplier != null) parts.add(supplier.title);
    if (d['from'] != null && d['to'] != null) parts.add('${d['from']} → ${d['to']}');
    if (d['reason'] != null) parts.add('причина: ${d['reason']}');
    if (d['attempt'] != null) parts.add('попытка ${d['attempt']}');
    if (d['error'] != null) parts.add('${d['error']}');
    for (final entry in d.entries) {
      if (const {'supplier', 'from', 'to', 'reason', 'attempt', 'error', 'idempotencyKey'}.contains(entry.key)) {
        continue;
      }
      if (entry.value is String || entry.value is num || entry.value is bool) {
        parts.add('${entry.key}: ${entry.value}');
      }
    }
    return parts.join(', ');
  }
}
