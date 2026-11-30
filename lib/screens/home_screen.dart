import 'package:flutter/material.dart';

import '../api/app_state.dart';
import '../api/models.dart';
import '../api/order_draft.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/city_art.dart';
import '../widgets/common.dart';
import 'order_screen.dart';
import 'wizard.dart';

/// Главная: поиск города, категории, карусель фото городов и текущая поездка.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const categories = ['Все', 'Города', 'Море', 'Горы'];
  String category = 'Все';
  String query = '';
  final controller = PageController(viewportFraction: 0.66);
  double pageValue = 0;

  Order? latest;
  int _loadedRevision = -1;
  String? _loadedUrl;

  @override
  void initState() {
    super.initState();
    controller.addListener(() {
      if (controller.hasClients) setState(() => pageValue = controller.page ?? 0);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.ordersRevision != _loadedRevision || state.baseUrl != _loadedUrl) {
      _loadedRevision = state.ordersRevision;
      _loadedUrl = state.baseUrl;
      _loadLatest();
    }
  }

  Future<void> _loadLatest() async {
    try {
      final page = await AppScope.read(context).api.listOrders(limit: 1);
      if (mounted) setState(() => latest = page.items.isEmpty ? null : page.items.first);
    } catch (_) {
      if (mounted) setState(() => latest = null);
    }
  }

  List<CityInfo> get shown => cities
      .where((c) => category == 'Все' || c.category == category)
      .where((c) => query.isEmpty || c.name.toLowerCase().contains(query.toLowerCase()))
      .toList();

  void startTrip([String? city]) {
    final draft = OrderDraft();
    if (city != null) {
      draft.to = city;
      if (draft.from == city) draft.from = 'Казань';
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteScreen(draft: draft)));
  }

  void _resetPage() {
    pageValue = 0;
    if (controller.hasClients) controller.jumpToPage(0);
  }

  @override
  Widget build(BuildContext context) {
    final list = shown;
    final page = pageValue.round().clamp(0, list.isEmpty ? 0 : list.length - 1);
    return AppBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadLatest,
          child: ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 120),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _SearchField(
                  onChanged: (v) => setState(() {
                    query = v.trim();
                    _resetPage();
                  }),
                  onSubmit: () => startTrip(list.isNotEmpty ? list[page].name : (query.isEmpty ? null : query)),
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SegmentedPill<String>(
                  items: [for (final c in categories) (c, c)],
                  value: category,
                  onChanged: (c) => setState(() {
                    category = c;
                    _resetPage();
                  }),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 340,
                child: list.isEmpty
                    ? Center(
                        child: TextButton(
                          onPressed: () => startTrip(query),
                          child: Text('Поехать в «$query»'),
                        ),
                      )
                    : PageView.builder(
                        controller: controller,
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final delta = (pageValue - i).abs().clamp(0.0, 1.0);
                          return Transform.scale(
                            scale: 1 - delta * 0.12,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: _CityCard(
                                city: list[i],
                                dim: delta,
                                onSelect: () => startTrip(list[i].name),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < list.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == page ? 18 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == page ? AppColors.segment : const Color(0x400B1323),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: latest == null
                    ? Glass(
                        onTap: startTrip,
                        child: const Row(
                          children: [
                            Icon(Icons.add_location_alt_outlined, color: AppColors.primary),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text('Собрать поездку', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontVariations: wght700)),
                            ),
                            Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                          ],
                        ),
                      )
                    : _LatestTripCard(order: latest!),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged, required this.onSubmit});
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        padding: const EdgeInsets.only(left: 14, right: 5),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(23),
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 18, offset: Offset(0, 6))],
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: AppColors.muted, size: 21),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: onChanged,
                onSubmitted: (_) => onSubmit(),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Найти город',
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                style: const TextStyle(fontSize: 15),
              ),
            ),
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onSubmit,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 19),
                ),
              ),
            ),
          ],
        ),
      );
}

class _CityCard extends StatelessWidget {
  const _CityCard({required this.city, required this.onSelect, this.dim = 0});
  final CityInfo city;
  final VoidCallback onSelect;
  final double dim;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 3),
          boxShadow: const [BoxShadow(color: Color(0x335A6F93), blurRadius: 24, offset: Offset(0, 12))],
        ),
        child: CityPhoto(
          city: city,
          height: 340,
          radius: 27,
          child: Stack(
            children: [
              // Затемнение снизу под текст.
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 170,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x000B1323), Color(0xB30B1323)],
                    ),
                  ),
                ),
              ),
              if (dim > 0) Positioned.fill(child: ColoredBox(color: Colors.white.withValues(alpha: dim * 0.25))),
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Opacity(
                  opacity: (1 - dim * 1.4).clamp(0.0, 1.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(city.name,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.4)),
                      Text(city.tagline, style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 12.5)),
                      const SizedBox(height: 12),
                      Material(
                        color: const Color(0x592B3645),
                        shape: const StadiumBorder(side: BorderSide(color: Color(0x4DFFFFFF))),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: onSelect,
                          child: const Padding(
                            padding: EdgeInsets.fromLTRB(16, 7, 6, 7),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text('Выбрать город',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontVariations: wght600, fontSize: 14)),
                                ),
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: Colors.white,
                                  child: Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.text),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _LatestTripCard extends StatelessWidget {
  const _LatestTripCard({required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) => Glass(
        padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderScreen(orderId: order.id, initial: order))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.work_outline_rounded, size: 15, color: AppColors.primary),
                SizedBox(width: 6),
                Text('Ваша поездка', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(order.from, style: _city, overflow: TextOverflow.ellipsis)),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 14),
                            child: Icon(Icons.flight_rounded, size: 17),
                          ),
                          Flexible(child: Text(order.to, style: _city, overflow: TextOverflow.ellipsis)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(Fmt.dayMonth(order.date), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                Container(width: 1, height: 34, color: AppColors.divider, margin: const EdgeInsets.symmetric(horizontal: 10)),
                Text(order.status.badge, style: TextStyle(fontSize: 11.5, color: order.status.color, fontWeight: FontWeight.w600, fontVariations: wght600)),
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
              ],
            ),
          ],
        ),
      );

  static const _city = TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.3);
}

/// Статус заказа маленьким текстом с иконкой (списки поездок).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(status.icon, size: 14, color: status.color),
          const SizedBox(width: 4),
          Text(status.badge, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, fontVariations: wght600, color: status.color)),
        ],
      );
}
