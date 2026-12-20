import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// A theme-aware card with optional hover lift and accent glow.
class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool enableHover;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.spaceMd),
    this.onTap,
    this.enableHover = false,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isHovered = widget.enableHover && _hovered;
    final surfaceColor = isHovered
        ? Color.alphaBlend(c.primary.withValues(alpha: 0.08), c.card)
        : c.card;

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter:
          widget.enableHover ? (_) => setState(() => _hovered = true) : null,
      onExit:
          widget.enableHover ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedContainer(
        duration: AppTheme.animFast,
        transform: Matrix4.translationValues(0, isHovered ? -3 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: isHovered
              ? [
                  BoxShadow(
                    color: c.primary.withValues(alpha: 0.24),
                    blurRadius: 20,
                    spreadRadius: 1,
                    offset: const Offset(0, 6),
                  ),
                ]
              : c.cardShadow,
        ),
        child: Material(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            child: AnimatedContainer(
              duration: AppTheme.animFast,
              padding: widget.padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(
                  color: isHovered ? c.primary : c.border,
                  width: isHovered ? 1.4 : 1.0,
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
