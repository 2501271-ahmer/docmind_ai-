import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../models/chat_mode_models.dart';
import '../theme.dart';
import '../widgets.dart';
import '../widgets/voice_mic_button.dart';
import 'citation_sheet.dart';

const _suggestions = ['Summarize the document', 'Key points', 'Make a quiz'];

class ChatScreen extends ConsumerStatefulWidget {
  final String? initialQuestion;
  final String? initialDocId;

  const ChatScreen({super.key, this.initialQuestion, this.initialDocId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _controller = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _selectedIds = <String>{};
  final _messages = <Map<String, dynamic>>[];
  String? _chatId;
  bool _sending = false;
  bool _uploading = false;
  bool _loadingSession = false;
  final ChatMode _mode = ChatMode.document;

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion?.trim();
    final docId = widget.initialDocId?.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final docs = await ref.read(documentsProvider.future);
      if (!mounted) return;
      final readyIds = docs
          .where((d) => d['status'] == 'ready')
          .map((d) => d['id'].toString())
          .toList();

      if (docId != null && docId.isNotEmpty && readyIds.contains(docId)) {
        await _selectDocument(docId);
      } else if (q != null && q.isNotEmpty) {
        setState(() {
          _selectedIds
            ..clear()
            ..addAll(readyIds);
          _chatId = null;
          _messages.clear();
        });
      }

      if (q != null && q.isNotEmpty && mounted) {
        await _send(q);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  List<String> _chatDocIds(Map<String, dynamic> chat) {
    final raw = chat['doc_ids'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return const [];
  }

  bool _chatMatchesDoc(Map<String, dynamic> chat, String docId) {
    final ids = _chatDocIds(chat);
    return ids.length == 1 && ids.first == docId;
  }

  Future<void> _selectDocument(String docId) async {
    setState(() {
      _selectedIds
        ..clear()
        ..add(docId);
      _chatId = null;
      _messages.clear();
      _loadingSession = true;
    });

    try {
      final chats = await ref.refresh(chatsProvider.future);
      if (!mounted || !_selectedIds.contains(docId) || _selectedIds.length != 1) {
        return;
      }
      final docChats = chats.where((ch) => _chatMatchesDoc(ch, docId)).toList();
      if (docChats.isNotEmpty) {
        await _loadSession(docChats.first);
      }
    } catch (_) {
      // Keep a clean empty session for this document if history fails to load.
    } finally {
      if (mounted) {
        setState(() => _loadingSession = false);
      }
    }
  }

  Future<void> _loadSession(Map<String, dynamic> chat) async {
    final chatId = chat['id'].toString();
    final docIds = _chatDocIds(chat);
    setState(() {
      _selectedIds
        ..clear()
        ..addAll(docIds);
      _chatId = chatId;
      _messages.clear();
      _loadingSession = true;
    });

    try {
      final msgs = await getChatMessages(chatId);
      if (!mounted || _chatId != chatId) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(msgs.map((m) => Map<String, dynamic>.from(m)));
      });
      _scrollToBottom();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load session: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingSession = false);
      }
    }
  }

  void _startNewSession() {
    setState(() {
      _chatId = null;
      _messages.clear();
    });
  }

  Future<void> _deleteSession(Map<String, dynamic> chat) async {
    final id = chat['id'].toString();
    try {
      await deleteChat(id);
      if (_chatId == id) {
        setState(() {
          _chatId = null;
          _messages.clear();
        });
      }
      ref.invalidate(chatsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete session: $e')),
        );
      }
    }
  }

  String _sessionTitleFromQuestion(String q) {
    final clean = q.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length <= 40) return clean;
    return '${clean.substring(0, 40)}...';
  }

  String _formatSessionTime(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month} $hh:$mm';
  }

  Future<void> _attach() async {
    final file = await FilePicker.pickFile();
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      await uploadDocument(file);
      ref.invalidate(documentsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Uploaded ${file.name}. Refreshing list...')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _exportChat() async {
    if (_messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No messages to save yet.')),
      );
      return;
    }
    final buf = StringBuffer('DocuMind AI - Chat Export\n');
    buf.writeln('=' * 30);
    for (final m in _messages) {
      final who = m['role'] == 'user' ? 'You' : 'DocuMind AI';
      buf.writeln('\n[$who]\n${m['content'] ?? ''}');
      final cits = List<Map<String, dynamic>>.from(m['citations'] ?? []);
      if (cits.isNotEmpty) {
        buf.writeln(
            'Sources: ${cits.map((c) => '[${c['n']}] ${c['doc_name']} (${c['location']})').join(', ')}');
      }
    }
    final bytes = utf8.encode(buf.toString());
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Save Chat as .txt',
      fileName: 'docmind_chat.txt',
      bytes: bytes,
    );
    if (saved != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chat saved as .txt')),
      );
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    if (_mode == ChatMode.document && _selectedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one ready document.')),
      );
      return;
    }

    if (preset == null) _controller.clear();
    setState(() {
      _sending = true;
      _messages.add({'role': 'user', 'content': text, 'citations': []});
    });
    _scrollToBottom();

    try {
      final docIds = _selectedIds.toList();
      if (_chatId == null) {
        final created =
            await createChat(_sessionTitleFromQuestion(text), docIds);
        _chatId = created['id'].toString();
        ref.invalidate(chatsProvider);
      }
      final res = await sendChatMessage(_chatId!, text, docIds);
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content': res['answer'] ?? '',
          'citations': List<Map<String, dynamic>>.from(res['citations'] ?? []),
        });
      });
    } catch (e) {
      setState(() {
        _messages
            .add({'role': 'assistant', 'content': 'Error: $e', 'citations': []});
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _showSessionsSheet(
      BuildContext context, List<Map<String, dynamic>> sessions) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Text('Sessions', style: t.titleMedium),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _startNewSession();
                    },
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Session'),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            if (sessions.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No saved sessions yet.', style: t.bodySmall),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: sessions.length,
                  itemBuilder: (_, i) {
                    final s = sessions[i];
                    final active = _chatId == s['id'].toString();
                    return ListTile(
                      leading: Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: active ? c.primary : c.muted,
                        size: 20,
                      ),
                      title: Text(
                        s['title']?.toString() ?? 'Session',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodyMedium?.copyWith(
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        _formatSessionTime(s['created_at']?.toString()),
                        style: t.bodySmall,
                      ),
                      trailing: IconButton(
                        icon: Icon(Icons.delete_outline_rounded,
                            size: 18, color: c.muted),
                        onPressed: () {
                          _deleteSession(s);
                          Navigator.pop(ctx);
                        },
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _loadSession(s);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    final wide = isWide(context);
    final docsAsync = ref.watch(documentsProvider);
    final chatsAsync = ref.watch(chatsProvider);

    final readyDocs = docsAsync.maybeWhen(
      data: (docs) => docs.where((d) => d['status'] == 'ready').toList(),
      orElse: () => <Map<String, dynamic>>[],
    );

    final allChats = chatsAsync.maybeWhen(
      data: (chats) => chats,
      orElse: () => <Map<String, dynamic>>[],
    );

    final activeDocId = _selectedIds.length == 1 ? _selectedIds.first : null;
    final visibleSessions = activeDocId != null
        ? allChats.where((ch) => _chatMatchesDoc(ch, activeDocId)).toList()
        : allChats;

    final activeNames = readyDocs
        .where((d) => _selectedIds.contains(d['id'].toString()))
        .map((d) => d['name']?.toString() ?? '')
        .toList();
    final headerTitle = activeNames.isEmpty
        ? 'Select a document'
        : activeNames.length == 1
            ? activeNames.first
            : '${activeNames.length} documents';

    final chatPane = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headerTitle,
                      style: t.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: activeNames.isEmpty ? c.muted : c.success,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          activeNames.isEmpty
                              ? 'No document selected'
                              : (_chatId == null
                                  ? 'New Session'
                                  : 'Saved Session'),
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!wide)
                IconButton(
                  icon: Icon(Icons.history_rounded, color: c.primary),
                  tooltip: 'Sessions',
                  onPressed: () =>
                      _showSessionsSheet(context, visibleSessions),
                ),
              IconButton(
                icon: Icon(Icons.add_comment_outlined, color: c.primary),
                tooltip: 'New Session',
                onPressed: _startNewSession,
              ),
              IconButton(
                icon: Icon(Icons.download_rounded, color: c.primary),
                tooltip: 'Save chat as .txt',
                onPressed: _exportChat,
              ),
              IconButton(
                icon: Icon(Icons.refresh_rounded, color: c.muted),
                onPressed: () {
                  ref.invalidate(documentsProvider);
                  ref.invalidate(chatsProvider);
                },
              ),
            ],
          ),
        ),
        if (!wide && readyDocs.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: readyDocs.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final doc = readyDocs[i];
                final id = doc['id'].toString();
                final selected = _selectedIds.contains(id);
                return InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _selectDocument(id),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: selected ? c.primaryGradient : null,
                      color: selected ? null : c.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: selected ? Colors.transparent : c.border),
                    ),
                    child: Text(
                      doc['name'] ?? '',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected ? c.onOrange : c.muted,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        Divider(height: 1, color: c.border),
        Expanded(
          child: _loadingSession
              ? Center(
                  child: CircularProgressIndicator(color: c.primary),
                )
              : _messages.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: c.primary.withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(Icons.chat_bubble_outline_rounded,
                                  size: 30, color: c.primary),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              activeNames.isEmpty
                                  ? 'Select a document to start a session'
                                  : 'Ask anything about $headerTitle',
                              style: t.titleMedium,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: _suggestions.map((s) {
                                return _HoverChipButton(
                                  label: s,
                                  c: c,
                                  t: t,
                                  onTap: () => _send(s),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_sending ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _messages.length) return const _ThinkingBubble();
                        final m = _messages[i];
                        final isUser = m['role'] == 'user';
                        final citations = List<Map<String, dynamic>>.from(
                            m['citations'] ?? []);
                        return Align(
                          alignment: isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            constraints: const BoxConstraints(maxWidth: 520),
                            decoration: BoxDecoration(
                              gradient: isUser ? c.primaryGradient : null,
                              color: isUser ? null : c.card,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(18),
                                topRight: const Radius.circular(18),
                                bottomLeft: Radius.circular(isUser ? 18 : 4),
                                bottomRight: Radius.circular(isUser ? 4 : 18),
                              ),
                              border:
                                  isUser ? null : Border.all(color: c.border),
                              boxShadow: isUser ? null : c.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SelectableText(
                                  m['content'] ?? '',
                                  style: t.bodyMedium?.copyWith(
                                    color: isUser ? c.onOrange : c.text,
                                  ),
                                ),
                                if (citations.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: citations.map((cit) {
                                      return CitationChip(
                                        label:
                                            '${cit['location'] ?? '[${cit['n']}]'}',
                                        onTap: () =>
                                            showCitationSheet(context, cit),
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: c.border),
              boxShadow: c.cardShadow,
            ),
            child: Row(
              children: [
                IconButton(
                  icon: _uploading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: c.primary),
                        )
                      : Icon(Icons.attach_file_rounded, color: c.muted),
                  onPressed: _uploading ? null : _attach,
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: 'Ask about selected document...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    ),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                VoiceMicButton(
                  onTranscript: (text) => _controller.text = text,
                  onAutoSend: (text) => _send(text),
                ),
                const SizedBox(width: 4),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: c.primaryGradient,
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    icon:
                        Icon(Icons.send_rounded, color: c.onOrange, size: 20),
                    onPressed: _sending ? null : _send,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    if (!wide) {
      return Scaffold(
        body: WarmBackground(
          child: SafeArea(child: PageContainer(child: chatPane)),
        ),
      );
    }

    return Scaffold(
      body: WarmBackground(
        child: SafeArea(
          child: PageContainer(
            child: Row(
              children: [
                Container(
                  width: 300,
                  decoration: BoxDecoration(
                    color: c.card,
                    border: Border(right: BorderSide(color: c.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text('Documents', style: t.titleMedium),
                      ),
                      Divider(height: 1, color: c.border),
                      Expanded(
                        flex: 5,
                        child: readyDocs.isEmpty
                            ? Center(
                                child: Text('No ready documents',
                                    style: t.bodySmall))
                            : ListView.separated(
                                padding: const EdgeInsets.all(12),
                                itemCount: readyDocs.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (_, i) {
                                  final doc = readyDocs[i];
                                  final id = doc['id'].toString();
                                  final selected = _selectedIds.contains(id);
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () => _selectDocument(id),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? c.primary.withValues(alpha: 0.14)
                                            : c.bg,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                            color: selected
                                                ? c.primary
                                                : c.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            selected
                                                ? Icons.check_circle_rounded
                                                : Icons.description_outlined,
                                            size: 18,
                                            color:
                                                selected ? c.primary : c.muted,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              doc['name'] ?? '',
                                              style: t.bodyMedium,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      Divider(height: 1, color: c.border),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                        child: Row(
                          children: [
                            Text('Sessions', style: t.titleMedium),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _startNewSession,
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text('New'),
                            ),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: c.border),
                      Expanded(
                        flex: 4,
                        child: visibleSessions.isEmpty
                            ? Center(
                                child: Text(
                                  activeDocId == null
                                      ? 'No sessions yet'
                                      : 'No history for this doc',
                                  style: t.bodySmall,
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(10),
                                itemCount: visibleSessions.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 6),
                                itemBuilder: (_, i) {
                                  final s = visibleSessions[i];
                                  final active =
                                      _chatId == s['id'].toString();
                                  return InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _loadSession(s),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? c.primary.withValues(alpha: 0.14)
                                            : c.bg,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: active
                                                ? c.primary
                                                : c.border),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.history_rounded,
                                            size: 16,
                                            color:
                                                active ? c.primary : c.muted,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  s['title']?.toString() ??
                                                      'Session',
                                                  style: t.bodySmall?.copyWith(
                                                    color: c.text,
                                                    fontWeight: active
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                Text(
                                                  _formatSessionTime(
                                                      s['created_at']
                                                          ?.toString()),
                                                  style: t.bodySmall
                                                      ?.copyWith(fontSize: 11),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            constraints: const BoxConstraints(),
                                            padding: const EdgeInsets.all(4),
                                            icon: Icon(
                                              Icons.delete_outline_rounded,
                                              size: 16,
                                              color: c.muted,
                                            ),
                                            onPressed: () => _deleteSession(s),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: chatPane),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HoverChipButton extends StatefulWidget {
  final String label;
  final AppColors c;
  final TextTheme t;
  final VoidCallback onTap;

  const _HoverChipButton({
    required this.label,
    required this.c,
    required this.t,
    required this.onTap,
  });

  @override
  State<_HoverChipButton> createState() => _HoverChipButtonState();
}

class _HoverChipButtonState extends State<_HoverChipButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: _hovered ? c.primary.withValues(alpha: 0.14) : c.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _hovered ? c.primary : c.border,
              width: _hovered ? 1.3 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: c.primary.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : c.cardShadow,
          ),
          child: Text(
            widget.label,
            style: widget.t.bodyMedium?.copyWith(
              color: _hovered ? c.primary : c.text,
              fontWeight: _hovered ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThinkingBubble extends StatefulWidget {
  const _ThinkingBubble();

  @override
  State<_ThinkingBubble> createState() => _ThinkingBubbleState();
}

class _ThinkingBubbleState extends State<_ThinkingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(4),
          ),
          border: Border.all(color: c.border),
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final v = ((_ctrl.value * 3) - i).clamp(0.0, 1.0);
              final opacity = 0.3 + 0.7 * (1 - (v - 0.5).abs() * 2);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: c.primary.withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
