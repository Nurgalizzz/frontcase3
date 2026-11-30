import 'package:flutter/material.dart';

import '../api/models.dart';
import '../format.dart';
import '../theme.dart';

/// Тексты статусов для пользователя — по contracts/statuses.md §3 и макету.

String supplierCompany(Supplier s) => switch (s) {
      Supplier.airline => 'Авиакомпания',
      Supplier.hotel => 'Гостиница',
      Supplier.insurance => 'Страховая компания',
      Supplier.transfer => 'Служба трансфера',
    };

String supplierPlace(Supplier s) => switch (s) {
      Supplier.airline => 'На рейсе',
      Supplier.hotel => 'В гостинице',
      Supplier.insurance => 'У страховой компании',
      Supplier.transfer => 'У службы трансфера',
    };

String rejectText(String? reason) => switch (reason) {
      'NO_AVAILABILITY' || null => 'Нет свободных мест',
      _ => 'Отказ: $reason',
    };

/// Подзаголовок шага в списке «Состояние услуг».
String stepSubtitle(Order order, OrderStep step) {
  switch (step.status) {
    case StepStatus.planned:
      return order.status == OrderStatus.pending ? 'В очереди' : 'Не оформлялась';
    case StepStatus.reserving:
      return 'Резервируем';
    case StepStatus.reserved:
      return step.supplier == Supplier.insurance ? 'Зарезервирована' : 'Зарезервирован';
    case StepStatus.confirming:
      return 'Подтверждаем';
    case StepStatus.confirmed:
      return confirmedDetails(order, step.supplier);
    case StepStatus.rejected:
      return rejectText(step.rejectReason);
    case StepStatus.unknown:
      return 'Уточняем результат';
    case StepStatus.cancelling:
      return 'Отмена в процессе';
    case StepStatus.cancelled:
      return 'Бронь отменена';
    case StepStatus.cancelFailed:
      return 'Отмена не подтверждена';
    case StepStatus.other:
      return step.status.raw;
  }
}

String confirmedDetails(Order order, Supplier? s) {
  switch (s) {
    case Supplier.airline:
      return '${order.from} → ${order.to}, ${Fmt.dayMonth(order.date)}';
    case Supplier.hotel:
      final h = order.section('hotel');
      final a = DateTime.tryParse(h['checkIn'] as String? ?? '');
      final b = DateTime.tryParse(h['checkOut'] as String? ?? '');
      return '${h['city'] ?? ''}, ${a != null && b != null ? Fmt.range(a, b) : ''}';
    case Supplier.insurance:
      final i = order.section('insurance');
      final plan = i['plan'] == 'EXTENDED' ? 'Расширенная' : 'Базовая';
      final from = DateTime.tryParse(i['from'] as String? ?? '') ?? order.date;
      final h = order.section('hotel');
      final to = DateTime.tryParse(i['to'] as String? ?? '') ?? DateTime.tryParse(h['checkOut'] as String? ?? '');
      return from != null && to != null ? '$plan, ${Fmt.range(from, to)}' : plan;
    case Supplier.transfer:
      final t = order.section('transfer');
      final time = DateTime.tryParse(t['time'] as String? ?? '');
      return '${t['pickup']} → ${t['dropoff']}'
          '${time != null ? '\n${Fmt.dayMonth(time)} в ${Fmt.two(time.hour)}:${Fmt.two(time.minute)}' : ''}';
    case null:
      return 'Подтверждено';
  }
}

/// Индикатор справа от шага.
Widget stepIndicator(StepStatus s) {
  switch (s) {
    case StepStatus.confirmed:
      return const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 24);
    case StepStatus.reserved:
      return const Icon(Icons.check_circle_outline_rounded, color: AppColors.primary, size: 22);
    case StepStatus.rejected:
      return Container(
          width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.warning, shape: BoxShape.circle));
    case StepStatus.cancelled:
      return const Icon(Icons.remove_circle_outline_rounded, color: AppColors.muted, size: 22);
    case StepStatus.cancelFailed:
      return const Icon(Icons.error_outline_rounded, color: AppColors.warning, size: 22);
    case StepStatus.unknown:
      return const Icon(Icons.schedule_rounded, color: AppColors.warning, size: 20);
    case StepStatus.reserving:
    case StepStatus.confirming:
    case StepStatus.cancelling:
      return const SizedBox(
          width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 1.8, color: AppColors.primary));
    case StepStatus.planned:
    case StepStatus.other:
      return const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.divider, size: 20);
  }
}

class OrderTexts {
  OrderTexts(this.title, this.message);
  final String title;
  final String? message;
}

/// Заголовок и пояснение для экрана заказа.
OrderTexts orderTexts(Order order) {
  final failed = _failedSupplier(order);
  switch (order.status) {
    case OrderStatus.pending:
      return OrderTexts('Оформляем поездку', 'Проверяем бронирования у поставщиков.');
    case OrderStatus.confirmed:
      return OrderTexts('Поездка подтверждена', 'Все четыре услуги оформлены.');
    case OrderStatus.compensating:
      return OrderTexts('Не удалось оформить поездку',
          '${failed != null ? '${supplierCompany(failed)} не подтвердила бронь. ' : ''}Отменяем уже оформленные услуги.');
    case OrderStatus.cancelled:
      return OrderTexts('Поездка не состоялась', '${failureText(order)} Остальные бронирования отменены.');
    case OrderStatus.manualIntervention:
      final stuck = order.steps.where((s) => s.status == StepStatus.cancelFailed).map((s) => s.supplier).nonNulls;
      final what = stuck.isEmpty ? 'одной из услуг' : stuck.map(_genitive).join(', ');
      return OrderTexts('Нужна проверка заказа', 'Не удалось подтвердить отмену $what.');
    case OrderStatus.unknown:
      return OrderTexts('Статус уточняется', null);
  }
}

String _genitive(Supplier s) => switch (s) {
      Supplier.airline => 'перелёта',
      Supplier.hotel => 'гостиницы',
      Supplier.insurance => 'страховки',
      Supplier.transfer => 'трансфера',
    };

Supplier? _failedSupplier(Order order) {
  final reason = order.failureReason;
  if (reason != null) {
    final s = Supplier.parse(reason.split('_').first);
    if (s != null) return s;
  }
  for (final st in order.steps) {
    if (st.status == StepStatus.rejected) return st.supplier;
  }
  return null;
}

/// Причина отмены (orders.failure_reason: HOTEL_REJECTED, AIRLINE_CONFIRM_FAILED, TRANSFER_UNRESOLVED…).
String failureText(Order order) {
  final reason = order.failureReason;
  final s = _failedSupplier(order);
  if (s == null) return reason != null ? 'Причина: $reason.' : 'Заказ отменён.';
  final step = order.step(s);
  if (reason == null || reason.endsWith('_REJECTED')) {
    return '${supplierPlace(s)} ${rejectText(step?.rejectReason).toLowerCase()}.';
  }
  if (reason.endsWith('_CONFIRM_FAILED')) return '${supplierCompany(s)} не подтвердила бронь.';
  if (reason.endsWith('_UNRESOLVED')) return '${supplierCompany(s)} не ответила вовремя.';
  return '${supplierCompany(s)}: $reason.';
}
