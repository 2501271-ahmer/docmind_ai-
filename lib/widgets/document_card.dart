import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme.dart';
import '../theme/app_theme.dart';
import 'glass_card.dart';

/// Responsive, overflow-safe document card with desktop hover actions and mobile menu.
class DocumentCard extends StatefulWidget {
  final Map<String, dynamic> doc;
  final VoidCallback onChat;
  final VoidCallback onStudy;
  final VoidCallback onSummarize;
  final VoidCallback onDelete;
  final VoidCallback? onRetry;

  const DocumentCard({
    super.key,
    required this.doc,
    required this.onChat,
    required this.onStudy,
    required this.onSummarize,
    required this.onDelete,
    this.onRetry,
  });

  @override
  State<DocumentCard> createState() => _DocumentCardState();
}

class _DocumentCardState extends State<DocumentCard> {
  bool _hovered = false;

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatRelativeTime(String? iso) {
    if (iso == null) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.MMMd().format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    final name = (widget.doc['name'] as String?) ?? 'Untitled';
    final ext = (widget.doc['ext'] as String?) ?? 'txt';
    final status = (widget.doc['status'] as String?) ?? 'queued';
    final size = (widget.doc['size'] as num?)?.toInt() ?? 0;
    final createdAt = widget.doc['created_at'] as String?;
    final typeColor = fileTypeColor(ext);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final isReady = status == 'ready';

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GlassCard(
        padding: const EdgeInsets.all(18),
        enableHover: true,
        onTap: isReady ? widget.onChat : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(Icons.description_rounded,
                      color: typeColor, size: 22),
                ),
                const SizedBox(width: AppTheme.spaceSm),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (isMobile)
                  _MobileOverflowMenu(
                    isReady: isReady,
                    onChat: widget.onChat,
                    onStudy: widget.onStudy,
                    onSummarize: widget.onSummarize,
                    onDelete: widget.onDelete,
                  ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMd),
            _StatusBadge(status: status, onRetry: widget.onRetry),
            const SizedBox(height: AppTheme.spaceMd),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_formatSize(size)} • ${_formatRelativeTime(createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodySmall,
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: anim, child: child),
                  ),
                  child: (!isMobile && _hovered)
                      ? Row(
                          key: const ValueKey('hover-actions'),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ActionIcon(
                              icon: Icons.chat_bubble_outline_rounded,
                              tooltip: 'Chat',
                              onTap: isReady ? widget.onChat : null,
                            ),
                            _ActionIcon(
                              icon: Icons.school_outlined,
                              tooltip: 'Study',
                              onTap: isReady ? widget.onStudy : null,
                            ),
                            _ActionIcon(
                              icon: Icons.summarize_outlined,
                              tooltip: 'Summarize',
                              onTap: isReady ? widget.onSummarize : null,
                            ),
                            _ActionIcon(
                              icon: Icons.delete_outline_rounded,
                              tooltip: 'Delete',
                              color: c.error,
                              bgColor: c.error.withValues(alpha: 0.12),
                              onTap: widget.onDelete,
                            ),
                          ],
                        )
                      : const SizedBox.shrink(key: ValueKey('no-actions')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MobileOverflowMenu extends StatelessWidget {
  final bool isReady;
  final VoidCallback onChat;
  final VoidCallback onStudy;
  final VoidCallback onSummarize;
  final VoidCallback onDelete;

  const _MobileOverflowMenu({
    required this.isReady,
    required this.onChat,
    required this.onStudy,
    required this.onSummarize,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: c.muted),
      color: c.card,
      onSelected: (val) {
        if (val == 'chat') onChat();
        if (val == 'study') onStudy();
        if (val == 'summarize') onSummarize();
        if (val == 'delete') onDelete();
      },
      itemBuilder: (_) => [
        PopupMenuItem(
            enabled: isReady, value: 'chat', child: const Text('Chat')),
        PopupMenuItem(
            enabled: isReady, value: 'study', child: const Text('Study')),
        PopupMenuItem(
            enabled: isReady,
            value: 'summarize',
            child: const Text('Summarize')),
        PopupMenuItem(
          value: 'delete',
          child: Text('Delete', style: TextStyle(color: c.error)),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  final VoidCallback? onRetry;

  const _StatusBadge({required this.status, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (status == 'ready') return _pill(context, 'Ready', c.success);
    if (status == 'failed') {
      return Wrap(
        spacing: AppTheme.spaceXs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _pill(context, 'Failed', c.error),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(36, 28),
              ),
              child: const Text('Retry', style: TextStyle(fontSize: 12)),
            ),
        ],
      );
    }
    return _pill(context, 'Processing', c.warning);
  }

  Widget _pill(BuildContext context, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppTheme.radiusPill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color? color;
  final Color? bgColor;

  const _ActionIcon({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color,
    this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.only(left: 4),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bgColor ?? Colors.transparent,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(icon, size: 18, color: color ?? c.muted),
          ),
        ),
      ),
    );
  }
}
