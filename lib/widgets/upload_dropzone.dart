import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/material.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// Compact drag-and-drop upload zone with per-file progress bars.
class UploadDropzone extends StatefulWidget {
  final ValueChanged<List<DropItem>> onFilesDropped;
  final VoidCallback onPickFiles;
  final Map<String, double> uploadProgress;

  const UploadDropzone({
    super.key,
    required this.onFilesDropped,
    required this.onPickFiles,
    this.uploadProgress = const {},
  });

  @override
  State<UploadDropzone> createState() => _UploadDropzoneState();
}

class _UploadDropzoneState extends State<UploadDropzone> {
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;

    return DropTarget(
      onDragEntered: (_) => setState(() => _dragging = true),
      onDragExited: (_) => setState(() => _dragging = false),
      onDragDone: (details) {
        setState(() => _dragging = false);
        widget.onFilesDropped(details.files);
      },
      child: AnimatedContainer(
        duration: AppTheme.animFast,
        padding: const EdgeInsets.all(AppTheme.spaceMd),
        decoration: BoxDecoration(
          color: _dragging ? c.primary.withValues(alpha: 0.12) : c.card,
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          border: Border.all(
            color: _dragging ? c.primary : c.border,
            width: _dragging ? 1.5 : 1,
          ),
          boxShadow: c.cardShadow,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  color: c.primary,
                ),
                const SizedBox(width: AppTheme.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Drag & drop documents here',
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'PDF, DOCX, PPTX, XLSX, CSV, TXT (up to 20 MB)',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: widget.onPickFiles,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.primary,
                    foregroundColor: c.onOrange,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Browse'),
                ),
              ],
            ),
            if (widget.uploadProgress.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spaceMd),
              ...widget.uploadProgress.entries.map(
                (e) => Padding(
                  padding: const EdgeInsets.only(top: AppTheme.spaceXs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.key, style: t.bodySmall),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: e.value,
                        color: c.primary,
                        backgroundColor: c.border,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
