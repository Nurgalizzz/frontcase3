import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/models.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Брони у имитатора поставщика (GET /admin/reservations) — проверка «дубля нет».
class ReservationsScreen extends StatefulWidget {
  const ReservationsScreen({super.key, required this.supplier, this.orderId});
  final Supplier supplier;

  /// Если задан — показываем только брони этого заказа.
  final String? orderId;

  @override
  State<ReservationsScreen> createState() => _ReservationsScreenState();
}

class _ReservationsScreenState extends State<ReservationsScreen> {
  List<SupplierReservation>? items;
  String? error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    try {
      var list = await AppScope.read(context).simulator(widget.supplier).reservations();
      if (widget.orderId != null) list = list.where((r) => r.orderId == widget.orderId).toList();
      list.sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
      if (mounted) {
        setState(() {
          items = list;
          error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: AppBackground(
          child: Column(children: [
            TopBar(title: 'Брони: ${widget.supplier.title}'),
            Expanded(
              child: items == null
                  ? Center(child: error == null ? const CircularProgressIndicator() : Text(error!))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                        children: [
                          ScreenTitle('${items!.length} ${_word(items!.length)}',
                              subtitle: widget.orderId != null
                                  ? 'По этому заказу у поставщика'
                                  : 'Все записи имитатора, порт ${widget.supplier.simulatorPort}'),
                          const SizedBox(height: 14),
                          if (items!.isEmpty)
                            const InfoNote('Записей нет')
                          else
                            Glass(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                              child: Column(children: [
                                for (var i = 0; i < items!.length; i++) ...[
                                  if (i > 0) const ThinDivider(indent: 0),
                                  ReservationTile(items![i]),
                                ],
                              ]),
                            ),
                        ],
                      ),
                    ),
            ),
          ]),
        ),
      );

  String _word(int n) {
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'запись';
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'записи';
    return 'записей';
  }
}

class ReservationTile extends StatelessWidget {
  const ReservationTile(this.r, {super.key});
  final SupplierReservation r;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (r.status) {
      'RESERVED' => ('Зарезервирована', AppColors.primary),
      'CONFIRMED' => ('Подтверждена', AppColors.success),
      'REJECTED' => ('Отказ', AppColors.warning),
      'CANCELLED' => (r.isTombstone ? 'Надгробие (отмена без брони)' : 'Отменена', AppColors.muted),
      _ => (r.status, AppColors.muted),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, fontVariations: wght700, color: color)),
            const Spacer(),
            Text(Fmt.dateTime(r.updatedAt), style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ]),
          const SizedBox(height: 3),
          Text('Бронь: ${r.reservationId ?? 'нет'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text('Заказ: ${r.orderId}', style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          if (r.reason != null) Text('Причина: ${r.reason}', style: const TextStyle(fontSize: 11.5, color: AppColors.warning)),
        ],
      ),
    );
  }
}
