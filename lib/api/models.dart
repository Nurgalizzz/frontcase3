import 'package:flutter/material.dart';

import '../theme.dart';

// Статусы и поставщики — contracts/statuses.md.

enum OrderStatus {
  pending('PENDING'),
  confirmed('CONFIRMED'),
  compensating('COMPENSATING'),
  cancelled('CANCELLED'),
  manualIntervention('MANUAL_INTERVENTION'),
  unknown('?');

  const OrderStatus(this.raw);
  final String raw;

  static OrderStatus parse(String? s) =>
      OrderStatus.values.firstWhere((e) => e.raw == s, orElse: () => OrderStatus.unknown);

  bool get isTerminal => this == confirmed || this == cancelled || this == manualIntervention;

  String get badge => switch (this) {
        pending => 'Оформляется',
        confirmed => 'Подтверждена',
        compensating => 'Отменяется',
        cancelled => 'Не состоялась',
        manualIntervention => 'Нужна проверка',
        unknown => '—',
      };

  Color get color => switch (this) {
        pending => AppColors.primary,
        confirmed => AppColors.success,
        compensating => AppColors.warning,
        cancelled => AppColors.muted,
        manualIntervention => AppColors.danger,
        unknown => AppColors.muted,
      };

  IconData get icon => switch (this) {
        pending => Icons.schedule_rounded,
        confirmed => Icons.check_circle_rounded,
        compensating => Icons.autorenew_rounded,
        cancelled => Icons.remove_circle_outline_rounded,
        manualIntervention => Icons.error_outline_rounded,
        unknown => Icons.help_outline_rounded,
      };
}

enum StepStatus {
  planned('PLANNED'),
  reserving('RESERVING'),
  reserved('RESERVED'),
  confirming('CONFIRMING'),
  confirmed('CONFIRMED'),
  rejected('REJECTED'),
  unknown('UNKNOWN'),
  cancelling('CANCELLING'),
  cancelled('CANCELLED'),
  cancelFailed('CANCEL_FAILED'),
  other('?');

  const StepStatus(this.raw);
  final String raw;

  static StepStatus parse(String? s) =>
      StepStatus.values.firstWhere((e) => e.raw == s, orElse: () => StepStatus.other);

  bool get inProgress => this == reserving || this == confirming || this == cancelling;
}

enum Supplier {
  airline('AIRLINE', 'Перелёт', Icons.flight_outlined, 8101),
  hotel('HOTEL', 'Гостиница', Icons.bed_outlined, 8102),
  insurance('INSURANCE', 'Страховка', Icons.verified_user_outlined, 8103),
  transfer('TRANSFER', 'Трансфер', Icons.directions_car_outlined, 8104);

  const Supplier(this.raw, this.title, this.icon, this.simulatorPort);
  final String raw;
  final String title;
  final IconData icon;
  final int simulatorPort;

  static Supplier? parse(String? s) {
    for (final v in Supplier.values) {
      if (v.raw == s) return v;
    }
    return null;
  }
}

// Ответы API — contracts/api.md.

class OrderStep {
  OrderStep({
    required this.supplierRaw,
    required this.status,
    required this.attempts,
    this.reservationId,
    this.pendingOperation,
    this.lastError,
    this.rejectReason,
    this.updatedAt,
  });

  final DateTime? updatedAt;
  final String supplierRaw;
  final StepStatus status;
  final int attempts;
  final String? reservationId;
  final String? pendingOperation;
  final String? lastError;
  final String? rejectReason;

  Supplier? get supplier => Supplier.parse(supplierRaw);

  factory OrderStep.fromJson(Map<String, dynamic> j) => OrderStep(
        supplierRaw: j['supplier'] as String,
        status: StepStatus.parse(j['status'] as String?),
        attempts: (j['attempts'] as num?)?.toInt() ?? 0,
        reservationId: j['reservationId'] as String?,
        pendingOperation: j['pendingOperation'] as String?,
        lastError: j['lastError'] as String?,
        rejectReason: j['rejectReason'] as String?,
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );
}

class Order {
  Order({
    required this.id,
    required this.status,
    required this.payload,
    required this.createdAt,
    required this.updatedAt,
    required this.steps,
    this.failureReason,
  });

  final String id;
  final OrderStatus status;
  final String? failureReason;
  final Map<String, dynamic> payload;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<OrderStep> steps;

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        status: OrderStatus.parse(j['status'] as String?),
        failureReason: j['failureReason'] as String?,
        payload: (j['payload'] as Map?)?.cast<String, dynamic>() ?? const {},
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
        steps: ((j['steps'] as List?) ?? const [])
            .map((e) => OrderStep.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );

  String get from => payload['from'] as String? ?? '—';
  String get to => payload['to'] as String? ?? '—';
  DateTime? get date => DateTime.tryParse(payload['date'] as String? ?? '');
  String get shortId => id.length > 8 ? '${id.substring(0, 8)}…' : id;

  List<Map<String, dynamic>> get travelers => ((payload['travelers'] as List?) ?? const [])
      .map((e) => (e as Map).cast<String, dynamic>())
      .toList();

  Map<String, dynamic> section(String key) => (payload[key] as Map?)?.cast<String, dynamic>() ?? const {};

  OrderStep? step(Supplier s) {
    for (final st in steps) {
      if (st.supplier == s) return st;
    }
    return null;
  }
}

class OrderPage {
  OrderPage(this.items, this.total);
  final List<Order> items;
  final int total;
}

class OrderEvent {
  OrderEvent({required this.id, required this.type, required this.data, this.stepId, this.createdAt});

  final int id;
  final String type;
  final String? stepId;
  final Map<String, dynamic> data;
  final DateTime? createdAt;

  factory OrderEvent.fromJson(Map<String, dynamic> j) => OrderEvent(
        id: (j['id'] as num).toInt(),
        type: j['type'] as String,
        stepId: j['stepId'] as String?,
        data: (j['data'] as Map?)?.cast<String, dynamic>() ?? const {},
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
      );
}

class BehaviorRule {
  BehaviorRule({required this.operation, required this.mode, this.delayMs = 0, this.times});

  final String operation;
  final String mode;
  final int delayMs;
  final int? times;

  Map<String, dynamic> toJson() => {
        'operation': operation,
        'mode': mode,
        'delayMs': delayMs,
        'times': times,
      };

  factory BehaviorRule.fromJson(Map<String, dynamic> j) => BehaviorRule(
        operation: j['operation'] as String,
        mode: j['mode'] as String,
        delayMs: (j['delayMs'] as num?)?.toInt() ?? 0,
        times: (j['times'] as num?)?.toInt(),
      );
}

/// Запись у имитатора поставщика (GET /admin/reservations).
/// Ключ идемпотентности = «<orderId>_<SUPPLIER>» (contracts/supplier.md).
class SupplierReservation {
  SupplierReservation({required this.idempotencyKey, required this.status, this.reservationId, this.reason, this.updatedAt});

  final String idempotencyKey;
  final String? reservationId;
  final String status;
  final String? reason;
  final DateTime? updatedAt;

  factory SupplierReservation.fromJson(Map<String, dynamic> j) => SupplierReservation(
        idempotencyKey: j['idempotencyKey'] as String? ?? '',
        reservationId: j['reservationId'] as String?,
        status: j['status'] as String? ?? '?',
        reason: j['reason'] as String?,
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );

  String get orderId => idempotencyKey.contains('_') ? idempotencyKey.substring(0, idempotencyKey.lastIndexOf('_')) : idempotencyKey;

  /// «Надгробие»: отмена пришла раньше брони, записи у поставщика нет.
  bool get isTombstone => status == 'CANCELLED' && reservationId == null;
}
