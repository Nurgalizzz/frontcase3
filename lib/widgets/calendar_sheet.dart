import 'package:flutter/material.dart';

import '../format.dart';
import '../theme.dart';
import 'common.dart';

/// Нижний лист «Дата вылета» с календарём, как на макете.
Future<DateTime?> pickDate(
  BuildContext context, {
  required String title,
  required String subtitle,
  required DateTime initial,
  DateTime? first,
}) =>
    showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFEEF2FA),
      barrierColor: const Color(0x66222B36),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      builder: (_) => _CalendarSheet(title: title, subtitle: subtitle, initial: initial, first: first ?? Fmt.today()),
    );

class _CalendarSheet extends StatefulWidget {
  const _CalendarSheet({required this.title, required this.subtitle, required this.initial, required this.first});
  final String title;
  final String subtitle;
  final DateTime initial;
  final DateTime first;

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  late DateTime selected = widget.initial;
  late DateTime month = DateTime(widget.initial.year, widget.initial.month);

  @override
  Widget build(BuildContext context) {
    final firstWeekday = DateTime(month.year, month.month, 1).weekday; // 1 = Пн
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final cells = <DateTime?>[
      for (var i = 1; i < firstWeekday; i++) null,
      for (var d = 1; d <= daysInMonth; d++) DateTime(month.year, month.month, d),
    ];
    final canGoBack = DateTime(month.year, month.month).isAfter(DateTime(widget.first.year, widget.first.month));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: const Color(0x330B1323), borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.4)),
                      const SizedBox(height: 2),
                      Text(widget.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
                GlassIconButton(icon: Icons.close_rounded, onTap: () => Navigator.pop(context), size: 34),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                GlassIconButton(
                  icon: Icons.chevron_left_rounded,
                  size: 34,
                  color: canGoBack ? AppColors.text : AppColors.muted,
                  onTap: canGoBack ? () => setState(() => month = DateTime(month.year, month.month - 1)) : null,
                ),
                Expanded(
                  child: Text(Fmt.monthYear(month),
                      textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600, fontVariations: wght600, fontSize: 16)),
                ),
                GlassIconButton(
                  icon: Icons.chevron_right_rounded,
                  size: 34,
                  onTap: () => setState(() => month = DateTime(month.year, month.month + 1)),
                ),
              ],
            ),
            Row(
              children: [
                for (final w in Fmt.weekdaysShort)
                  Expanded(
                    child: Text(w,
                        textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15,
              children: [
                for (final d in cells)
                  if (d == null)
                    const SizedBox()
                  else
                    _DayCell(
                      day: d,
                      selected: _same(d, selected),
                      enabled: !d.isBefore(widget.first),
                      onTap: () => setState(() => selected = d),
                    ),
              ],
            ),
            const SizedBox(height: 6),
            const ThinDivider(indent: 0),
            const SizedBox(height: 12),
            Center(
              child: Text(Fmt.weekdayFull(selected),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, fontWeight: FontWeight.w500, fontVariations: wght500)),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: () => Navigator.pop(context, selected), child: const Text('Выбрать дату')),
          ],
        ),
      ),
    );
  }

  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.selected, required this.enabled, required this.onTap});
  final DateTime day;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: enabled ? onTap : null,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? const Color(0xFF3A6874) : Colors.transparent,
              boxShadow: selected ? const [BoxShadow(color: Color(0x403A6874), blurRadius: 10, offset: Offset(0, 4))] : null,
            ),
            child: Text(
              '${day.day}',
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500, fontVariations: wght(selected ? FontWeight.w700 : FontWeight.w500),
                fontSize: 15,
                color: selected ? Colors.white : (enabled ? AppColors.text : const Color(0x400B1323)),
              ),
            ),
          ),
        ),
      );
}
