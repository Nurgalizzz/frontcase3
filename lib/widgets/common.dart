import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Фон: мягкий серо-голубой градиент с размытыми светлыми пятнами, как на макете.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bgMid, AppColors.bgBottom],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(top: -120, right: -80, child: _Blob(size: 320, color: Color(0x66FFFFFF))),
            const Positioned(top: 260, left: -140, child: _Blob(size: 300, color: Color(0x40C9DDF2))),
            const Positioned(bottom: -100, right: -60, child: _Blob(size: 280, color: Color(0x55FFFFFF))),
            Positioned.fill(child: child),
          ],
        ),
      );
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
          ),
        ),
      );
}

/// «Стеклянная» карточка: полупрозрачный белый, светлая обводка, мягкая тень.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
    this.strong = false,
    this.blur = false,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final VoidCallback? onTap;
  final bool strong;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    Widget content = Material(
      color: strong ? AppColors.glassStrong : AppColors.glass,
      borderRadius: r,
      child: InkWell(
        borderRadius: r,
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (blur) {
      content = ClipRRect(
        borderRadius: r,
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18), child: content),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: AppColors.glassBorder, width: 1),
        boxShadow: const [BoxShadow(color: AppColors.shadow, blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: content,
    );
  }
}

/// Вложенная ячейка внутри карточки (поле мастера).
class GlassCell extends StatelessWidget {
  const GlassCell({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 11)});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.glassStrong,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// Поле: иконка · маленькая подпись · жирное значение · ›.
class FieldRow extends StatelessWidget {
  const FieldRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
    this.trailing,
    this.chevron = true,
    this.dense = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool chevron;
  final bool dense;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: dense ? 6 : 11, horizontal: 2),
          child: Row(
            children: [
              Icon(icon, size: 21, color: AppColors.textSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted, height: 1.1)),
                    const SizedBox(height: 3),
                    Text(value,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, fontVariations: wght700, letterSpacing: -0.2)),
                  ],
                ),
              ),
              ?trailing,
              if (chevron && onTap != null)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 22),
                ),
            ],
          ),
        ),
      );
}

class ThinDivider extends StatelessWidget {
  const ThinDivider({super.key, this.indent = 34});
  final double indent;
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, thickness: 0.8, color: AppColors.divider, indent: indent);
}

// Старое имя.
class RowDivider extends ThinDivider {
  const RowDivider({super.key});
}

/// Иконка в светлой скруглённой плашке (сводка, подтверждённый заказ).
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.size = 40});
  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.tile,
          borderRadius: BorderRadius.circular(size * 0.32),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Icon(icon, size: size * 0.52, color: AppColors.textSecondary),
      );
}

/// Кнопка-иконка в стеклянном круге / квадрате.
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({super.key, required this.icon, required this.onTap, this.size = 36, this.circle = true, this.color});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;
  final bool circle;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.glassStrong,
        shape: circle
            ? const CircleBorder(side: BorderSide(color: AppColors.glassBorder))
            : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.glassBorder)),
        elevation: 0,
        child: InkWell(
          customBorder: circle ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: onTap,
          child: SizedBox(width: size, height: size, child: Icon(icon, size: size * 0.5, color: color ?? AppColors.text)),
        ),
      );
}

/// Шапка экрана: «‹ Заголовок» (+ «Шаг 2 из 4») и действие справа.
class TopBar extends StatelessWidget implements PreferredSizeWidget {
  const TopBar({super.key, required this.title, this.subtitle, this.trailing, this.showBack = true});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool showBack;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              if (showBack)
                IconButton(
                  padding: const EdgeInsets.only(left: 12, right: 2),
                  constraints: const BoxConstraints(),
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              else
                const SizedBox(width: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, fontVariations: wght600, letterSpacing: -0.2)),
                    if (subtitle != null)
                      Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              if (trailing != null) Padding(padding: const EdgeInsets.only(right: 16), child: trailing),
            ],
          ),
        ),
      );
}

/// Шапка шага мастера.
PreferredSizeWidget wizardAppBar(BuildContext context, {required String title, int? step}) => TopBar(
      title: title,
      trailing: step != null
          ? Text('Шаг $step из 4', style: const TextStyle(fontSize: 12, color: AppColors.muted))
          : null,
    );

/// Прогресс шагов: пройденные — с галочкой, текущий — кольцо, будущие — пустые.
class WizardProgress extends StatelessWidget {
  const WizardProgress({super.key, required this.step, this.total = 4});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              _dot(i),
              if (i < total)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i < step ? AppColors.primary : const Color(0x330B1323),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
            ],
          ],
        ),
      );

  Widget _dot(int i) {
    if (i < step) {
      return Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: const Icon(Icons.check_rounded, size: 12, color: Colors.white),
      );
    }
    if (i == step) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.primary, width: 2.5),
        ),
      );
    }
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x400B1323), width: 1.4),
      ),
    );
  }
}

/// Карточка маршрута «Омск ┄✈┄ Москва» с инверсионным следом самолёта справа.
class RouteCard extends StatelessWidget {
  const RouteCard({super.key, required this.from, required this.to, this.subtitle, this.action, this.big = false, this.extra});
  final String from;
  final String to;
  final String? subtitle;
  final Widget? action;
  final bool big;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final cityStyle = TextStyle(fontSize: big ? 21 : 16, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.3);
    return Glass(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _ContrailPainter())),
          Padding(
            padding: EdgeInsets.fromLTRB(18, big ? 18 : 13, 14, big ? 18 : 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: Text(from, style: cityStyle, overflow: TextOverflow.ellipsis)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(children: [
                        const _Dots(),
                        Icon(Icons.flight_rounded, size: big ? 22 : 18, color: AppColors.text),
                        const _Dots(),
                      ]),
                    ),
                    Flexible(child: Text(to, style: cityStyle, overflow: TextOverflow.ellipsis)),
                    const Spacer(),
                    ?action,
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(subtitle!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
                if (extra != null) ...[const SizedBox(height: 10), extra!],
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots();
  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < 5; i++)
            Container(
              width: 2.4,
              height: 1.4,
              margin: const EdgeInsets.symmetric(horizontal: 1.1),
              color: AppColors.muted,
            ),
        ],
      );
}

class _ContrailPainter extends CustomPainter {
  const _ContrailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Лёгкая «облачная» подложка справа.
    final glow = Paint()
      ..shader = RadialGradient(colors: [const Color(0x80CFE2F3), const Color(0x00CFE2F3)])
          .createShader(Rect.fromCircle(center: Offset(size.width * 0.9, size.height * 0.9), radius: size.height * 1.2));
    canvas.drawRect(Offset.zero & size, glow);

    final path = Path()
      ..moveTo(size.width * 0.5, size.height * 1.05)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.85, size.width * 0.9, size.height * 0.32);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..shader = const LinearGradient(colors: [Color(0x00FFFFFF), Color(0xE6FFFFFF)])
          .createShader(Offset.zero & size);
    canvas.drawPath(path, paint);

    // Самолётик в конце следа.
    final plane = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.flight_rounded.codePoint),
        style: TextStyle(
          fontSize: size.height * 0.32,
          fontFamily: Icons.flight_rounded.fontFamily,
          package: Icons.flight_rounded.fontPackage,
          color: const Color(0xCCFFFFFF),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(size.width * 0.9, size.height * 0.3);
    canvas.rotate(math.pi / 4);
    plane.paint(canvas, Offset(-plane.width / 2, -plane.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Подсказка с иконкой «i» в кружке.
class InfoNote extends StatelessWidget {
  const InfoNote(this.text, {super.key, this.color = AppColors.muted, this.icon = Icons.info_outline_rounded, this.textColor});
  final String text;
  final Color color;
  final IconData icon;
  final Color? textColor;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 18, color: color)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(text,
                style: TextStyle(fontSize: 13, color: textColor ?? AppColors.textSecondary, height: 1.35)),
          ),
        ],
      );
}

/// Нижняя область с кнопками и подписью.
class BottomAction extends StatelessWidget {
  const BottomAction({super.key, required this.children, this.caption});
  final List<Widget> children;
  final String? caption;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ...children,
            if (caption != null) ...[
              const SizedBox(height: 8),
              Text(caption!, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
            ],
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, fontVariations: wght800, letterSpacing: -0.2));
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.subtitle, this.size = 28});
  final String text;
  final String? subtitle;
  final double size;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text,
              style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, fontVariations: wght800, height: 1.12, letterSpacing: -0.6)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
          ],
        ],
      );
}

/// Сегментированный переключатель: стеклянная «таблетка», выбранный сегмент тёмный.
class SegmentedPill<T> extends StatelessWidget {
  const SegmentedPill({super.key, required this.items, required this.value, required this.onChanged, this.height = 38});
  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(height / 2),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          children: [
            for (final (v, label) in items)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value ? AppColors.segment : Colors.transparent,
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600, fontVariations: wght600,
                        color: v == value ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Маленький логотип «Поездка» в шапке вкладок.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key});
  @override
  Widget build(BuildContext context) => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.route_rounded, size: 18, color: AppColors.primary),
          SizedBox(width: 6),
          Text('Поездка', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, fontVariations: wght600)),
        ],
      );
}

/// Ссылка «Изменить».
class EditLink extends StatelessWidget {
  const EditLink({super.key, required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Изменить', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontVariations: wght600, fontSize: 12.5)),
        ),
      );
}

void showSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
