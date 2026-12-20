import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// Styled 40px-tall sort dropdown pill with hover color & glow.
class SortDropdownPill extends StatefulWidget {
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  const SortDropdownPill({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  State<SortDropdownPill> createState() => _SortDropdownPillState();
}

class _SortDropdownPillState extends State<SortDropdownPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: PopupMenuButton<String>(
        initialValue: widget.value,
        onSelected: widget.onChanged,
        color: c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          side: BorderSide(color: c.border),
        ),
        itemBuilder: (_) => widget.options
            .map(
              (opt) => PopupMenuItem<String>(
                value: opt,
                child: Text(opt, style: t.bodyMedium),
              ),
            )
            .toList(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceMd),
          decoration: BoxDecoration(
            color: _hovered ? c.primary.withValues(alpha: 0.14) : c.card,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(
              color: _hovered ? c.primary : c.border,
              width: _hovered ? 1.3 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: c.primary.withValues(alpha: 0.20),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.sort_rounded,
                size: 16,
                color: _hovered ? c.primary : c.muted,
              ),
              const SizedBox(width: AppTheme.spaceSm),
              Text(
                widget.value,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _hovered ? c.primary : c.text,
                ),
              ),
              const SizedBox(width: AppTheme.spaceXs),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: _hovered ? c.primary : c.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
