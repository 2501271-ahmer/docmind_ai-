import 'dart:async';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api.dart';
import '../theme.dart';
import '../theme/app_theme.dart';
import '../widgets/document_card.dart';
import '../widgets/documents_shimmer.dart';
import '../widgets/filter_chip_pill.dart';
import '../widgets/hero_ask_bar.dart';
import '../widgets/sort_dropdown_pill.dart';
import '../widgets/stat_pills_row.dart';
import '../widgets/upload_dropzone.dart';
import '../widgets/view_mode_toggle.dart';

const _filters = ['All', 'PDFs', 'Spreadsheets', 'Docs', 'Slides'];

class DocumentsScreen extends ConsumerStatefulWidget {
  final String? userName;

  const DocumentsScreen({super.key, this.userName});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _searchCtrl = TextEditingController();
  final _askCtrl = TextEditingController();
  String _filter = 'All';
  String _sortBy = 'Recent';
  bool _isGrid = true;
  final Map<String, double> _uploadProgress = {};
  Timer? _pollTimer;

  @override
  void dispose() {
    _pollTimer?.cancel();
    _searchCtrl.dispose();
    _askCtrl.dispose();
    super.dispose();
  }

  void _syncPolling(List<Map<String, dynamic>> docs) {
    final hasQueued = docs.any((d) => d['status'] == 'queued');
    if (hasQueued && _pollTimer == null) {
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        if (mounted) ref.invalidate(documentsProvider);
      });
    } else if (!hasQueued && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    final base = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final name = widget.userName?.trim();
    return (name != null && name.isNotEmpty) ? '$base, $name' : base;
  }

  Future<void> _pickAndUpload() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    await _uploadPlatformFile(file);
  }

  Future<void> _uploadDroppedFiles(List<DropItem> files) async {
    for (final item in files) {
      setState(() => _uploadProgress[item.name] = 0.4);
      try {
        final bytes = await item.readAsBytes();
        await uploadDocumentBytes(item.name, bytes);
        if (mounted) {
          setState(() => _uploadProgress.remove(item.name));
          ref.invalidate(documentsProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Uploaded ${item.name}')),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() => _uploadProgress.remove(item.name));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e')),
          );
        }
      }
    }
  }

  Future<void> _uploadPlatformFile(PlatformFile file) async {
    setState(() => _uploadProgress[file.name] = 0.4);
    try {
      await uploadDocument(file);
      if (mounted) {
        setState(() => _uploadProgress.remove(file.name));
        ref.invalidate(documentsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Uploaded ${file.name}')),
        );
      }
    } catch (e) {
      final msg = e is DioException
          ? (e.response?.data is Map ? e.response?.data['detail'] : null) ??
              e.message ??
              '$e'
          : '$e';
      if (mounted) {
        setState(() => _uploadProgress.remove(file.name));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $msg')),
        );
      }
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> doc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text('Remove "${doc['name']}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await deleteDocument(doc['id'] as String);
      ref.invalidate(documentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted ${doc['name']}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  bool _matchesFilter(Map<String, dynamic> doc, String filter) {
    final ext = (doc['ext'] as String? ?? '').toLowerCase();
    switch (filter) {
      case 'PDFs':
        return ext == 'pdf';
      case 'Spreadsheets':
        return ext == 'xlsx' || ext == 'xls' || ext == 'csv';
      case 'Docs':
        return ext == 'docx' || ext == 'doc' || ext == 'txt' || ext == 'md';
      case 'Slides':
        return ext == 'pptx' || ext == 'ppt';
      default:
        return true;
    }
  }

  List<Map<String, dynamic>> _filterAndSort(List<Map<String, dynamic>> docs) {
    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = docs.where((d) {
      if (!_matchesFilter(d, _filter)) return false;
      if (query.isEmpty) return true;
      return (d['name'] as String? ?? '').toLowerCase().contains(query);
    }).toList();

    if (_sortBy == 'Name') {
      filtered.sort((a, b) =>
          (a['name'] as String? ?? '').compareTo(b['name'] as String? ?? ''));
    } else if (_sortBy == 'Size') {
      filtered.sort((a, b) =>
          ((b['size'] as num?) ?? 0).compareTo((a['size'] as num?) ?? 0));
    }
    return filtered;
  }

  Widget _buildSearchField() {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    return SizedBox(
      height: 40,
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) => setState(() {}),
        style: t.bodyMedium,
        decoration: InputDecoration(
          hintText: 'Search documents...',
          hintStyle: t.bodyMedium?.copyWith(color: c.muted),
          prefixIcon: Icon(Icons.search, size: 18, color: c.muted),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          filled: true,
          fillColor: c.card,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            borderSide: BorderSide(color: c.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            borderSide: BorderSide(color: c.primary),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildChips(List<Map<String, dynamic>> docs) {
    return _filters.map((f) {
      final count = docs.where((d) => _matchesFilter(d, f)).length;
      return FilterChipPill(
        label: '$f ($count)',
        selected: _filter == f,
        onTap: () => setState(() => _filter = f),
      );
    }).toList();
  }

  Widget _buildToolbar(double width, List<Map<String, dynamic>> docs) {
    final sort = SortDropdownPill(
      value: _sortBy,
      options: const ['Recent', 'Name', 'Size'],
      onChanged: (v) => setState(() => _sortBy = v),
    );
    final toggle = ViewModeToggle(
      isGrid: _isGrid,
      onChanged: (v) => setState(() => _isGrid = v),
    );

    if (width >= 900) {
      return Row(
        children: [
          SizedBox(width: 220, child: _buildSearchField()),
          const SizedBox(width: AppTheme.spaceSm),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _buildChips(docs)
                    .map((c) => Padding(
                          padding: const EdgeInsets.only(right: AppTheme.spaceSm),
                          child: c,
                        ))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spaceSm),
          sort,
          const SizedBox(width: AppTheme.spaceSm),
          toggle,
        ],
      );
    }

    if (width >= 600) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _buildSearchField()),
              const SizedBox(width: AppTheme.spaceSm),
              sort,
              const SizedBox(width: AppTheme.spaceSm),
              toggle,
            ],
          ),
          const SizedBox(height: AppTheme.spaceSm),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: _buildChips(docs),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSearchField(),
        const SizedBox(height: AppTheme.spaceSm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _buildChips(docs)
                .map((c) => Padding(
                      padding: const EdgeInsets.only(right: AppTheme.spaceSm),
                      child: c,
                    ))
                .toList(),
          ),
        ),
        const SizedBox(height: AppTheme.spaceSm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [sort, toggle],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    final docsAsync = ref.watch(documentsProvider);

    return Container(
      decoration: BoxDecoration(
        color: c.bg,
        gradient: RadialGradient(
          center: const Alignment(0.9, -0.9),
          radius: 1.0,
          colors: [
            c.primary.withValues(alpha: 0.14),
            c.primary.withValues(alpha: 0.03),
            Colors.transparent,
          ],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppTheme.maxContentWidth),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final cols = width >= 900 ? 3 : (width >= 600 ? 2 : 1);

              return ListView(
                padding: const EdgeInsets.all(AppTheme.spaceLg),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _greeting(),
                              style: t.headlineSmall?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Upload documents or ask anything across your library.',
                              style: t.bodyMedium?.copyWith(color: c.muted),
                            ),
                          ],
                        ),
                      ),
                      Tooltip(
                        message: 'Refresh',
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: IconButton(
                            onPressed: () => ref.invalidate(documentsProvider),
                            icon: Icon(Icons.refresh_rounded, color: c.text),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTheme.spaceSm),
                      SizedBox(
                        height: 40,
                        child: FilledButton.icon(
                          onPressed: _pickAndUpload,
                          style: FilledButton.styleFrom(
                            backgroundColor: c.primary,
                            foregroundColor: c.onOrange,
                          ),
                          icon: const Icon(Icons.upload_file_rounded, size: 18),
                          label: const Text('Upload'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceLg),
                  HeroAskBar(
                    controller: _askCtrl,
                    onSubmit: (q) {
                      final trimmed = q.trim();
                      if (trimmed.isEmpty) {
                        context.go('/chat');
                        return;
                      }
                      _askCtrl.clear();
                      context.go('/chat?q=${Uri.encodeComponent(trimmed)}');
                    },
                  )
                      .animate()
                      .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
                      .slideY(begin: 0.06, end: 0, duration: 300.ms),
                  const SizedBox(height: AppTheme.spaceMd),
                  UploadDropzone(
                    onFilesDropped: _uploadDroppedFiles,
                    onPickFiles: _pickAndUpload,
                    uploadProgress: _uploadProgress,
                  )
                      .animate()
                      .fadeIn(
                          delay: 80.ms,
                          duration: 320.ms,
                          curve: Curves.easeOutCubic)
                      .slideY(
                          begin: 0.06,
                          end: 0,
                          delay: 80.ms,
                          duration: 320.ms),
                  const SizedBox(height: AppTheme.spaceLg),
                  docsAsync.when(
                    loading: () => DocumentsShimmer(crossAxisCount: cols),
                    error: (err, _) => Center(
                      child: Text('Error loading documents: $err',
                          style: t.bodyMedium?.copyWith(color: c.muted)),
                    ),
                    data: (docs) {
                      _syncPolling(docs);
                      final readyCount =
                          docs.where((d) => d['status'] == 'ready').length;
                      final procCount =
                          docs.where((d) => d['status'] == 'queued').length;
                      final visible = _filterAndSort(docs);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          StatPillsRow(
                            total: docs.length,
                            ready: readyCount,
                            processing: procCount,
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          _buildToolbar(width, docs),
                          const SizedBox(height: AppTheme.spaceMd),
                          if (visible.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 48),
                              child: Center(
                                child: Column(
                                  children: [
                                    Icon(Icons.folder_open_rounded,
                                            size: 52, color: c.primary)
                                        .animate(
                                            onPlay: (ctrl) =>
                                                ctrl.repeat(reverse: true))
                                        .moveY(
                                            begin: -4,
                                            end: 4,
                                            duration: 1800.ms,
                                            curve: Curves.easeInOut),
                                    const SizedBox(height: AppTheme.spaceSm),
                                    Text('No documents found',
                                        style: t.titleLarge),
                                    const SizedBox(height: AppTheme.spaceXs),
                                    Text(
                                      'Upload a PDF, DOCX, PPTX, XLSX, or CSV to get started.',
                                      style: t.bodyMedium
                                          ?.copyWith(color: c.muted),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else if (_isGrid)
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: visible.length,
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 380,
                                mainAxisExtent: 196,
                                crossAxisSpacing: AppTheme.spaceMd,
                                mainAxisSpacing: AppTheme.spaceMd,
                              ),
                              itemBuilder: (_, i) {
                                final doc = visible[i];
                                final delayMs = (i * 45).clamp(0, 320);
                                return DocumentCard(
                                  doc: doc,
                                  onChat: () => context.go('/chat?docId=${doc['id']}'),
                                  onStudy: () => context.go('/study?docId=${doc['id']}'),
                                  onSummarize: () => context.go('/study?docId=${doc['id']}'),
                                  onDelete: () => _confirmDelete(doc),
                                  onRetry: _pickAndUpload,
                                )
                                    .animate(key: ValueKey(doc['id']))
                                    .fadeIn(
                                      delay: delayMs.ms,
                                      duration: 280.ms,
                                      curve: Curves.easeOutCubic,
                                    )
                                    .slideY(
                                      begin: 0.08,
                                      end: 0,
                                      delay: delayMs.ms,
                                      duration: 280.ms,
                                      curve: Curves.easeOutCubic,
                                    );
                              },
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: visible.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: AppTheme.spaceSm),
                              itemBuilder: (_, i) {
                                final doc = visible[i];
                                final delayMs = (i * 35).clamp(0, 280);
                                return DocumentCard(
                                  doc: doc,
                                  onChat: () => context.go('/chat?docId=${doc['id']}'),
                                  onStudy: () => context.go('/study?docId=${doc['id']}'),
                                  onSummarize: () => context.go('/study?docId=${doc['id']}'),
                                  onDelete: () => _confirmDelete(doc),
                                  onRetry: _pickAndUpload,
                                )
                                    .animate(key: ValueKey(doc['id']))
                                    .fadeIn(
                                      delay: delayMs.ms,
                                      duration: 240.ms,
                                      curve: Curves.easeOutCubic,
                                    )
                                    .slideX(
                                      begin: -0.03,
                                      end: 0,
                                      delay: delayMs.ms,
                                      duration: 240.ms,
                                      curve: Curves.easeOutCubic,
                                    );
                              },
                            ),
                        ],
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
