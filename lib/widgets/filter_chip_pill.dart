import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// Reusable 40px-tall filter chip pill with animated hover color & glow.
class FilterChipPill extends StatefulWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const FilterChipPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  State<FilterChipPill> createState() => _FilterChipPillState();
}

class _FilterChipPillState extends State<FilterChipPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final selected = widget.selected;
    final bgColor = selected
        ? null
        : (_hovered ? c.primary.withValues(alpha: 0.14) : c.card);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          boxShadow: _hovered
              ? [
                  BoxShadow(
                    color: c.primary.withValues(alpha: selected ? 0.35 : 0.22),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: selected ? c.primaryGradient : null,
                color: bgColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                border: Border.all(
                  color: selected
                      ? Colors.transparent
                      : (_hovered ? c.primary : c.border),
                  width: _hovered && !selected ? 1.3 : 1.0,
                ),
              ),
              child: Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? c.onOrange
                      : (_hovered ? c.primary : c.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
