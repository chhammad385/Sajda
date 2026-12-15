import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// A rounded content card. Kept for backward compatibility; now uses the
/// refined card theme and tighter header typography.
class SectionCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.smd),
                child: Row(
                  children: [
                    Expanded(child: Text(title!, style: AppText.heading)),
                    ?trailing,
                  ],
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

/// An eyebrow + title header used above screen sections (outside cards).
class SectionHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Widget? action;
  const SectionHeader({super.key, required this.title, this.eyebrow, this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.smd, top: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(eyebrow!.toUpperCase(),
                        style: AppText.eyebrow.copyWith(color: AppColors.gold)),
                  ),
                Text(title, style: AppText.heading.copyWith(fontSize: 19)),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// A small explanatory note — used to communicate calculation and reporting
/// caveats honestly.
class InfoNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const InfoNote(this.text, {super.key, this.icon = Icons.info_outline});

  @override
  Widget build(BuildContext context) {
    final color = context.onSoft;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text,
              style: AppText.caption.copyWith(color: color, height: 1.4)),
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: AppColors.gold),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(title, textAlign: TextAlign.center, style: AppText.heading),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: context.onSoft)),
            ],
            if (action != null) ...[
              const SizedBox(height: AppSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A pill badge used for statuses — always pairs a colour with an icon.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  const StatusBadge(this.label, this.color, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: AppText.caption.copyWith(
                  color: color, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Small coloured status dot (used in the calendar and lists).
class StatusDot extends StatelessWidget {
  final Color color;
  final double size;
  final bool hollow;
  const StatusDot(this.color, {super.key, this.size = 7, this.hollow = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: hollow ? Colors.transparent : color,
        shape: BoxShape.circle,
        border: hollow ? Border.all(color: color, width: 1.3) : null,
      ),
    );
  }
}

/// A slim labelled progress bar.
class ProgressBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  const ProgressBar(
      {super.key, required this.value, required this.color, this.height = 8});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        backgroundColor: context.altSurface,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

/// The Sajda brand mark: an eight-point geometric star inside a soft disc.
class SajdaMark extends StatelessWidget {
  final double size;
  final Color? background;
  final Color? star;
  const SajdaMark({super.key, this.size = 34, this.background, this.star});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.emerald,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.56, size * 0.56),
          painter: _StarPainter(star ?? AppColors.goldSoft),
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  final Color color;
  _StarPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path();
    const points = 8;
    for (int i = 0; i < points * 2; i++) {
      final radius = i.isEven ? r : r * 0.46;
      final a = (math.pi / points) * i - math.pi / 2;
      final p = Offset(c.dx + radius * math.cos(a), c.dy + radius * math.sin(a));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}

/// A compact stat cell (number over label) for dashboards and reports.
class StatCell extends StatelessWidget {
  final String value;
  final String label;
  final Color? valueColor;
  final IconData? icon;
  final CrossAxisAlignment align;
  const StatCell({
    super.key,
    required this.value,
    required this.label,
    this.valueColor,
    this.icon,
    this.align = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: align,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: valueColor ?? AppColors.emerald),
          const SizedBox(height: 6),
        ],
        Text(value,
            style: AppText.title.copyWith(
                fontSize: 22,
                color: valueColor,
                fontFeatures: AppText.num.fontFeatures)),
        const SizedBox(height: 2),
        Text(label,
            style: AppText.caption.copyWith(color: context.onSoft)),
      ],
    );
  }
}
