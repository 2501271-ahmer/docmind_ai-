import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// Compact row of Total / Ready / Processing stat pills with hover highlight.
class StatPillsRow extends StatelessWidget {
  final int total;
  final int ready;
  final int processing;

  const StatPillsRow({
    super.key,
    required this.total,
    required this.ready,
    required this.processing,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Wrap(
      spacing: AppTheme.spaceSm,
      runSpacing: AppTheme.spaceSm,
      children: [
        _StatPill(label: 'Total', count: total, color: c.primary),
        _StatPill(label: 'Ready', count: ready, color: c.success),
        _StatPill(label: 'Processing', count: processing, color: c.warning),
      ],
    );
  }
}

class _StatPill extends StatefulWidget {
  final String label;
  final int count;
  final Color color;

  const _StatPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  State<_StatPill> createState() => _StatPillState();
}

class _StatPillState extends State<_StatPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -1.5 : 0, 0),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd,
          vertical: AppTheme.spaceXs + 2,
        ),
        decoration: BoxDecoration(
          color: _hovered
              ? widget.color.withValues(alpha: 0.14)
              : c.card,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          border: Border.all(
            color: _hovered ? widget.color : c.border,
          ),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.20),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration:
                  BoxDecoration(color: widget.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppTheme.spaceSm),
            Text(
              '${widget.label}: ${widget.count}',
              style: t.bodySmall?.copyWith(
                color: _hovered ? widget.color : c.text,
                fontWeight: _hovered ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
