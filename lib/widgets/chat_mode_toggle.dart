import 'package:flutter/material.dart';

import '../models/chat_mode_models.dart';
import '../theme/app_theme.dart';

/// Segmented toggle for [Document Mode | Ask Anything] + optional library search.
class ChatModeToggle extends StatelessWidget {
  final ChatMode mode;
  final bool searchLibrary;
  final ValueChanged<ChatMode> onModeChanged;
  final ValueChanged<bool> onSearchLibraryChanged;

  const ChatModeToggle({
    super.key,
    required this.mode,
    required this.searchLibrary,
    required this.onModeChanged,
    required this.onSearchLibraryChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.spaceMd,
      runSpacing: AppTheme.spaceSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<ChatMode>(
          segments: const [
            ButtonSegment(
              value: ChatMode.document,
              icon: Icon(Icons.description_outlined, size: 16),
              label: Text('Document Mode'),
            ),
            ButtonSegment(
              value: ChatMode.anything,
              icon: Icon(Icons.auto_awesome, size: 16),
              label: Text('Ask Anything'),
            ),
          ],
          selected: {mode},
          onSelectionChanged: (set) => onModeChanged(set.first),
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return AppTheme.primaryOrange.withValues(alpha: 0.22);
              }
              return AppTheme.glassSurface;
            }),
          ),
        ),
        if (mode == ChatMode.anything)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Switch(
                value: searchLibrary,
                activeThumbColor: AppTheme.primaryOrange,
                onChanged: onSearchLibraryChanged,
              ),
              Text('Also search my library', style: AppTheme.bodyMuted),
            ],
          ),
      ],
    );
  }
}

/// Small badge shown on each assistant answer.
class AnswerSourceBadge extends StatelessWidget {
  final bool isFromDocuments;

  const AnswerSourceBadge({super.key, required this.isFromDocuments});

  @override
  Widget build(BuildContext context) {
    final color = isFromDocuments ? AppTheme.primaryOrange : AppTheme.textSecondary;
    final label = isFromDocuments ? 'From your documents' : 'General knowledge';
    final icon = isFromDocuments ? Icons.menu_book_rounded : Icons.public_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(label, style: AppTheme.caption.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// Suggested prompt chips shown on an empty chat.
class SuggestedPromptChips extends StatelessWidget {
  final ValueChanged<String> onPromptTap;

  const SuggestedPromptChips({super.key, required this.onPromptTap});

  static const List<String> _prompts = [
    'Summarize my latest document',
    'Explain this concept simply',
    'Make a quiz',
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppTheme.spaceSm,
      runSpacing: AppTheme.spaceSm,
      alignment: WrapAlignment.center,
      children: _prompts
          .map(
            (prompt) => ActionChip(
              label: Text(prompt, style: AppTheme.bodyMuted),
              backgroundColor: AppTheme.glassSurface,
              side: const BorderSide(color: AppTheme.glassBorder),
              onPressed: () => onPromptTap(prompt),
            ),
          )
          .toList(),
    );
  }
}
