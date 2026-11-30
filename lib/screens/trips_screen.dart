import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../api/app_state.dart';
import '../api/models.dart';
import '../api/order_draft.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/city_art.dart';
import '../widgets/common.dart';
import 'home_screen.dart' show StatusChip;
import 'order_screen.dart';
import 'wizard.dart';

/// «Ваши поездки» — история заказов (GET /orders, новые сверху).
class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  static const pageSize = 20;
  List<Order> orders = [];
  int total = 0;
  ApiException? error;
  bool loading = true;
  Timer? timer;
  int _revision = -1;
  String? _url;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (orders.any((o) => !o.status.isTerminal)) _load(silent: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    if (s.ordersRevision != _revision || s.baseUrl != _url) {
      _revision = s.ordersRevision;
      _url = s.baseUrl;
      _load();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => loading = true);
    try {
      final page = await AppScope.read(context).api.listOrders(limit: orders.length > pageSize ? orders.length : pageSize);
      if (!mounted) return;
      setState(() {
        orders = page.items;
        total = page.total;
        error = null;
      });
    } on ApiException catch (e) {
      if (mounted && (!silent || orders.isEmpty)) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadMore() async {
    try {
      final page = await AppScope.read(context).api.listOrders(limit: pageSize, offset: orders.length);
      final known = orders.map((o) => o.id).toSet();
      setState(() {
        orders = [...orders, ...page.items.where((o) => !known.contains(o.id))];
        total = page.total;
      });
    } on ApiException catch (e) {
      setState(() => error = e);
    }
  }

  void _newTrip() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteScreen(draft: OrderDraft())));

  @override
  Widget build(BuildContext context) => AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(padding: EdgeInsets.fromLTRB(20, 10, 20, 0), child: AppLogo()),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                child: Row(children: [
                  const Expanded(child: ScreenTitle('Ваши поездки')),
                  GlassIconButton(icon: Icons.add_rounded, onTap: _newTrip, size: 38),
                ]),
              ),
              Expanded(child: _body()),
            ],
          ),
        ),
      );

  Widget _body() {
    if (loading && orders.isEmpty) return const Center(child: CircularProgressIndicator());
    if (error != null && orders.isEmpty) {
      return _Empty(
        icon: Icons.wifi_off_rounded,
        title: 'Нет связи',
        text: '${error!.message}\nПроверьте, что бэкенд запущен, и адрес сервера в профиле.',
        action: OutlinedButton(onPressed: _load, child: const Text('Повторить')),
      );
    }
    if (orders.isEmpty) {
      return _Empty(
        icon: Icons.luggage_outlined,
        title: 'Поездок пока нет',
        text: 'Соберите первую: перелёт, гостиница, страховка и трансфер одним заказом.',
        action: FilledButton(onPressed: _newTrip, child: const Text('Собрать поездку')),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        itemCount: orders.length + (orders.length < total ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          if (i >= orders.length) {
            _loadMore();
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _TripCard(order: orders[i]);
        },
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) => Glass(
        padding: const EdgeInsets.all(10),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => OrderScreen(orderId: order.id, initial: order))),
        child: Row(
          children: [
            CityPhoto(city: cityFor(order.to), height: 92, width: 92, radius: 16),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(status: order.status),
                  const SizedBox(height: 6),
                  Row(children: [
                    Flexible(child: Text(order.from, style: _city, overflow: TextOverflow.ellipsis)),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.flight_rounded, size: 15),
                    ),
                    Flexible(child: Text(order.to, style: _city, overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 2),
                  Text('${Fmt.dayMonth(order.date)}, ${Fmt.people(order.travelers.length)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(order.shortId, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ],
        ),
      );

  static const _city = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.3);
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.text, required this.action});
  final IconData icon;
  final String title;
  final String text;
  final Widget action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 52, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontVariations: wght800)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 18),
            action,
          ]),
        ),
      );
}
