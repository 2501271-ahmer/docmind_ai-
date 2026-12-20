import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api.dart';
import '../theme.dart';
import '../widgets.dart';

const _tabs = [('summary', 'Summary'), ('quiz', 'Quiz'), ('flashcards', 'Flashcards')];

class StudyScreen extends ConsumerStatefulWidget {
  final String? initialDocId;
  const StudyScreen({super.key, this.initialDocId});

  @override
  ConsumerState<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends ConsumerState<StudyScreen> {
  String? _docId;
  String _type = 'summary';
  bool _loading = false;
  Map<String, dynamic>? _result;
  final _quizAnswers = <int, String>{};
  int _cardIndex = 0;
  bool _flipped = false;
  int _reviewed = 0;
  int _known = 0;

  @override
  void initState() {
    super.initState();
    _docId = widget.initialDocId;
  }

  Future<void> _generate() async {
    if (_docId == null) return;
    setState(() {
      _loading = true;
      _result = null;
      _quizAnswers.clear();
      _cardIndex = 0;
      _flipped = false;
      _reviewed = 0;
      _known = 0;
    });
    try {
      final res = await generateStudy(_docId!, _type);
      setState(() => _result = res);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _rateCard(int total, bool knowIt) {
    setState(() {
      _reviewed++;
      if (knowIt) _known++;
      _flipped = false;
      _cardIndex = (_cardIndex + 1) % total;
    });
  }

  double _progressValue() {
    if (_result == null) return 0;
    if (_type == 'quiz') {
      final q = List.from(_result!['questions'] ?? []);
      return q.isEmpty ? 0 : _quizAnswers.length / q.length;
    }
    if (_type == 'flashcards') {
      final cards = List.from(_result!['cards'] ?? []);
      return cards.isEmpty ? 0 : (_cardIndex + 1) / cards.length;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final t = Theme.of(context).textTheme;
    final docsAsync = ref.watch(documentsProvider);
    final readyDocs = docsAsync.maybeWhen(
      data: (docs) => docs.where((d) => d['status'] == 'ready').toList(),
      orElse: () => <Map<String, dynamic>>[],
    );

    if (_docId == null && readyDocs.isNotEmpty) {
      _docId = readyDocs.first['id'].toString();
    }

    return Scaffold(
      body: WarmBackground(
        child: SafeArea(
          child: PageContainer(
            child: Padding(
              padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Study Tools', style: t.headlineSmall),
                const SizedBox(height: 12),
                if (readyDocs.isEmpty)
                  const AppCard(child: Text('No ready documents available. Upload one first.'))
                else
                  DropdownButtonFormField<String>(
                    initialValue: readyDocs.any((d) => d['id'] == _docId)
                        ? _docId
                        : readyDocs.first['id'].toString(),
                    decoration: const InputDecoration(labelText: 'Document'),
                    dropdownColor: c.card,
                    items: readyDocs
                        .map((d) => DropdownMenuItem(
                              value: d['id'].toString(),
                              child: Text(d['name'] ?? '', overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _docId = v),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: _tabs.map((tab) {
                    final selected = _type == tab.$1;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() {
                            _type = tab.$1;
                            _result = null;
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: selected ? c.primaryGradient : null,
                              color: selected ? null : c.card,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: selected ? Colors.transparent : c.border),
                            ),
                            child: Text(
                              tab.$2,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: selected ? c.onOrange : c.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progressValue(),
                    minHeight: 6,
                    backgroundColor: c.border,
                    valueColor: AlwaysStoppedAnimation(c.primary),
                  ),
                ),
                const SizedBox(height: 12),
                GradientButton(
                  label: _loading ? 'Generating...' : 'Generate',
                  icon: Icons.auto_awesome_rounded,
                  loading: _loading,
                  onPressed: _docId == null ? null : _generate,
                ),
                const SizedBox(height: 14),
                Expanded(child: _buildResult(c, t)),
              ],
            ),
          ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(AppColors c, TextTheme t) {
    if (_loading) return Center(child: CircularProgressIndicator(color: c.primary));
    if (_result == null) {
      return Center(child: Text('Pick a document and tap Generate.', style: t.bodySmall));
    }

    if (_type == 'summary') {
      final points = List<String>.from(_result!['key_points'] ?? []);
      return ListView(
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Summary', style: t.titleMedium),
                const SizedBox(height: 8),
                Text(_result!['summary']?.toString() ?? '', style: t.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (points.isNotEmpty)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Key Points', style: t.titleMedium),
                  const SizedBox(height: 8),
                  ...points.map((p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 7, right: 10),
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                            ),
                            Expanded(child: Text(p, style: t.bodyMedium)),
                          ],
                        ),
                      )),
                ],
              ),
            ),
        ],
      );
    }

    if (_type == 'quiz') {
      final questions = List<Map<String, dynamic>>.from(_result!['questions'] ?? []);
      return ListView.builder(
        itemCount: questions.length,
        itemBuilder: (_, i) {
          final q = questions[i];
          final options = List<String>.from(q['options'] ?? []);
          final picked = _quizAnswers[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}. ${q['question']}', style: t.titleMedium),
                  const SizedBox(height: 10),
                  ...options.map((opt) {
                    final isCorrect = opt == q['answer'];
                    final isPicked = opt == picked;
                    Color borderColor = c.border;
                    Color bg = c.bg;
                    if (picked != null && isCorrect) {
                      borderColor = c.success;
                      bg = c.success.withValues(alpha: 0.14);
                    } else if (isPicked && !isCorrect) {
                      borderColor = c.error;
                      bg = c.error.withValues(alpha: 0.14);
                    }
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _quizAnswers[i] = opt),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(opt, style: t.bodyMedium),
                        ),
                      ),
                    );
                  }),
                  if (picked != null && q['explanation'] != null)
                    Text('Explanation: ${q['explanation']}', style: t.bodySmall),
                ],
              ),
            ),
          );
        },
      );
    }

    final cards = List<Map<String, dynamic>>.from(_result!['cards'] ?? []);
    if (cards.isEmpty) return Center(child: Text('No flashcards generated.', style: t.bodySmall));
    final card = cards[_cardIndex];
    final rate = _reviewed == 0 ? 0 : ((_known / _reviewed) * 100).round();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Card ${_cardIndex + 1} of ${cards.length}', style: t.titleMedium),
            Text('Reviewed: $_reviewed · Success: $rate%', style: t.bodySmall),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _flipped = !_flipped),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _flipped ? pi : 0),
              duration: const Duration(milliseconds: 350),
              builder: (_, angle, _) {
                final showBack = angle > pi / 2;
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: Transform(
                    alignment: Alignment.center,
                    transform: showBack ? Matrix4.rotationY(pi) : Matrix4.identity(),
                    child: AppCard(
                      padding: const EdgeInsets.all(24),
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                showBack ? 'ANSWER' : 'QUESTION',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: c.primary,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                (showBack ? card['back'] : card['front'])?.toString() ?? '',
                                style: t.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              Text('Tap card to flip', style: t.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.warning,
                  side: BorderSide(color: c.warning),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => _rateCard(cards.length, false),
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Review'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: 'Know it',
                icon: Icons.check_rounded,
                onPressed: () => _rateCard(cards.length, true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
