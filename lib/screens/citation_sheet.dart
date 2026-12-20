import 'package:flutter/material.dart';
import '../theme.dart';

void showCitationSheet(BuildContext context, Map<String, dynamic> citation) {
  final c = AppColors.of(context);
  final t = Theme.of(context).textTheme;
  final docName = (citation['doc_name'] ?? 'Document').toString();
  final ext = docName.contains('.') ? docName.split('.').last : '';
  final fColor = fileTypeColor(ext);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: fColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.menu_book_rounded, color: fColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '[${citation['n']}] $docName',
                      style: t.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('${citation['location'] ?? 'Document'}', style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: 24, color: c.border),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: c.border),
                ),
                child: SelectableText(
                  citation['excerpt']?.toString() ?? '',
                  style: t.bodyMedium,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
