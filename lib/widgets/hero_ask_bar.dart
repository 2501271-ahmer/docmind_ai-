import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';
import 'voice_mic_button.dart';

/// Hero "Ask Anything" input bar shown at the top of the Documents screen.
class HeroAskBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSubmit;

  const HeroAskBar({
    super.key,
    required this.controller,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;

    return GlassCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome,
            color: c.primary,
            size: 20,
          )
              .animate(onPlay: (ctrl) => ctrl.repeat(reverse: true))
              .scale(
                begin: const Offset(0.92, 0.92),
                end: const Offset(1.12, 1.12),
                duration: 1600.ms,
                curve: Curves.easeInOut,
              )
              .rotate(begin: -0.04, end: 0.04, duration: 1600.ms),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: TextField(
              controller: controller,
              style: t.bodyMedium,
              onSubmitted: onSubmit,
              decoration: InputDecoration(
                hintText: 'Ask anything or pick a document...',
                hintStyle: t.bodyMedium?.copyWith(color: c.muted),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
              ),
            ),
          ),
          VoiceMicButton(
            onTranscript: (text) => controller.text = text,
            onAutoSend: onSubmit,
          ),
          const SizedBox(width: AppTheme.spaceXs),
          Tooltip(
            message: 'Ask Anything',
            child: Container(
              decoration: BoxDecoration(
                gradient: c.primaryGradient,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: [
                  BoxShadow(
                    color: c.primary.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () => onSubmit(controller.text),
                icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                color: c.onOrange,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
