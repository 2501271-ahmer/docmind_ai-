import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../api.dart';
import '../models/story_models.dart';
import '../services/story_service.dart';
import '../theme.dart';

const _purpleAccent = Color(0xFF7C3AED);
const _indigoAccent = Color(0xFF4F46E5);
const _storyGradient = LinearGradient(
  colors: [_purpleAccent, _indigoAccent],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

class StoryScreen extends ConsumerStatefulWidget {
  final String? initialDocId;
  const StoryScreen({super.key, this.initialDocId});

  @override
  ConsumerState<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends ConsumerState<StoryScreen> {
  final _storyService = const StoryService();
  final _topicController = TextEditingController();
  final _followUpController = TextEditingController();
  final _scrollController = ScrollController();
  final _tts = FlutterTts();

  String? _selectedDocId;
  String _selectedDocName = '';
  StoryStyle _selectedStyle = StoryStyle.storyMode;

  bool _loadingStory = false;
  bool _loadingFollowUp = false;
  bool _loadingQuiz = false;
  bool _isSpeaking = false;
  String? _error;

  LearningStory? _currentStory;
  List<LearningStory> _savedStories = [];
  final List<StoryFollowUp> _followUps = [];
  List<StoryQuizQuestion> _quizQuestions = [];
  final Map<int, String> _quizAnswers = {};
  double _readingProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _selectedDocId = widget.initialDocId;
    _scrollController.addListener(_onScroll);
    _initTts();
    _loadSavedStories();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.48);
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients || _currentStory == null) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final progress = (_scrollController.offset / max).clamp(0.0, 1.0);
    if ((progress - _readingProgress).abs() >= 0.05) {
      setState(() => _readingProgress = progress);
      _storyService.updateReadingProgress(_currentStory!.id, progress);
    }
  }

  Future<void> _loadSavedStories() async {
    final stories = await _storyService.loadSavedStories();
    if (mounted) setState(() => _savedStories = stories);
  }

  Future<void> _generateStory() async {
    if (_selectedDocId == null) return;
    await _stopSpeaking();
    setState(() {
      _loadingStory = true;
      _error = null;
      _followUps.clear();
      _quizQuestions = [];
      _quizAnswers.clear();
      _readingProgress = 0.0;
    });

    try {
      final story = await _storyService.generateStory(
        documentId: _selectedDocId!,
        documentName: _selectedDocName,
        topic: _topicController.text,
        style: _selectedStyle,
      );
      if (mounted) {
        setState(() => _currentStory = story);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loadingStory = false);
    }
  }

  Future<void> _toggleSpeech() async {
    if (_currentStory == null) return;
    if (_isSpeaking) {
      await _stopSpeaking();
      return;
    }
    setState(() => _isSpeaking = true);
    await _tts.speak(_currentStory!.toSpeakableText());
  }

  Future<void> _stopSpeaking() async {
    await _tts.stop();
    if (mounted) setState(() => _isSpeaking = false);
  }

  Future<void> _saveCurrentStory() async {
    if (_currentStory == null) return;
    final toSave = _currentStory!.copyWith(readingProgress: _readingProgress);
    await _storyService.saveStory(toSave);
    await _loadSavedStories();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Story saved to your library.')),
      );
    }
  }

  Future<void> _askFollowUp() async {
    final question = _followUpController.text.trim();
    if (question.isEmpty || _currentStory == null || _loadingFollowUp) return;
    setState(() => _loadingFollowUp = true);
    _followUpController.clear();
    try {
      final answer = await _storyService.askFollowUp(
        story: _currentStory!,
        question: question,
      );
      if (mounted) setState(() => _followUps.add(answer));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingFollowUp = false);
    }
  }

  Future<void> _generateQuiz() async {
    if (_currentStory == null || _loadingQuiz) return;
    setState(() {
      _loadingQuiz = true;
      _quizQuestions = [];
      _quizAnswers.clear();
    });
    try {
      final questions = await _storyService.generateQuiz(story: _currentStory!);
      if (mounted) setState(() => _quizQuestions = questions);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingQuiz = false);
    }
  }

  void _openSavedStoriesSheet() {
    final c = AppColors.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) {
            if (_savedStories.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No saved stories yet. Generate a story and tap Save!',
                    style: TextStyle(color: c.muted),
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return ListView.separated(
              controller: controller,
              padding: const EdgeInsets.all(20),
              itemCount: _savedStories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final story = _savedStories[i];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: c.border),
                  ),
                  title: Text(story.title, style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${story.documentName} • ${story.style.label} • ${story.estimatedReadMinutes} min read',
                    style: TextStyle(color: c.muted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: c.error),
                    onPressed: () async {
                      await _storyService.deleteSavedStory(story.id);
                      await _loadSavedStories();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _currentStory = story;
                      _readingProgress = story.readingProgress;
                      _followUps.clear();
                      _quizQuestions = [];
                      _quizAnswers.clear();
                    });
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _topicController.dispose();
    _followUpController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final docsAsync = ref.watch(documentsProvider);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: CustomScrollView(
                controller: _scrollController,
                slivers: [
                  SliverToBoxAdapter(child: _buildHeader(c)),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  SliverToBoxAdapter(child: _buildConfigCard(c, docsAsync)),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                  SliverToBoxAdapter(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: _buildBodyState(c),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(AppColors c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: _storyGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: c.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Story-Based Learning',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'Turn your documents into engaging, accurate stories.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: _openSavedStoriesSheet,
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.bookmarks_outlined, size: 18),
            label: Text('Saved (${_savedStories.length})'),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigCard(AppColors c, AsyncValue<List<Map<String, dynamic>>> docsAsync) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('1. Select Document', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          docsAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (err, _) => Text('Could not load documents: $err', style: TextStyle(color: c.error)),
            data: (docs) {
              if (docs.isEmpty) {
                return Text(
                  'No uploaded documents found. Upload a document first.',
                  style: TextStyle(color: c.muted),
                );
              }
              return DropdownButtonFormField<String>(
                initialValue: docs.any((d) => d['id'].toString() == _selectedDocId) ? _selectedDocId : null,
                decoration: InputDecoration(
                  hintText: 'Choose a document',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                items: docs.map((doc) {
                  final id = doc['id'].toString();
                  final name = (doc['name'] ??
                          doc['filename'] ??
                          doc['file_name'] ??
                          doc['original_filename'] ??
                          doc['title'] ??
                          'Document')
                      .toString();
                  return DropdownMenuItem(value: id, child: Text(name, overflow: TextOverflow.ellipsis));
                }).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  final match = docs.firstWhere((d) => d['id'].toString() == val);
                  setState(() {
                    _selectedDocId = val;
                    _selectedDocName = (match['name'] ??
                            match['filename'] ??
                            match['file_name'] ??
                            match['original_filename'] ??
                            match['title'] ??
                            'Document')
                        .toString();
                  });
                },
              );
            },
          ),
          const SizedBox(height: 16),
          Text('2. Topic or Chapter', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _topicController,
            decoration: InputDecoration(
              hintText: 'e.g., Chapter 3: Neural Networks (leave blank for overview)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 16),
          Text('3. Choose Story Style', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: StoryStyle.values.map((style) {
              final selected = _selectedStyle == style;
              return _HoverStoryStyleChip(
                label: style.label,
                selected: selected,
                accent: _purpleAccent,
                c: c,
                onTap: () => setState(() => _selectedStyle = style),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          Text(_selectedStyle.description, style: TextStyle(color: c.muted, fontSize: 12)),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: _storyGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: FilledButton.icon(
                onPressed: (_selectedDocId == null || _loadingStory) ? null : _generateStory,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.auto_awesome_rounded),
                label: Text(_loadingStory ? 'Generating Story...' : 'Generate Learning Story'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBodyState(AppColors c) {
    if (_loadingStory) {
      return Container(
        key: const ValueKey('loading'),
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            const CircularProgressIndicator(color: _purpleAccent),
            const SizedBox(height: 16),
            Text('Crafting your ${_selectedStyle.label}...', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    if (_error != null) {
      return Container(
        key: const ValueKey('error'),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.error.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Icon(Icons.error_outline_rounded, color: c.error, size: 36),
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: c.text), textAlign: TextAlign.center),
          ],
        ),
      );
    }

    if (_currentStory == null) {
      return Container(
        key: const ValueKey('empty'),
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.border),
        ),
        child: Column(
          children: [
            Icon(Icons.menu_book_rounded, color: _purpleAccent.withValues(alpha: 0.7), size: 48),
            const SizedBox(height: 12),
            Text(
              'Select a document and story style above to begin.',
              style: TextStyle(color: c.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return _buildStoryReader(c, _currentStory!);
  }

  Widget _buildStoryReader(AppColors c, LearningStory story) {
    return Column(
      key: ValueKey(story.id),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Story header, reading progress & action buttons
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.border),
            boxShadow: c.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Chip(
                    label: Text(story.style.label),
                    backgroundColor: _purpleAccent.withValues(alpha: 0.14),
                    labelStyle: const TextStyle(color: _purpleAccent, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    avatar: const Icon(Icons.schedule_rounded, size: 16),
                    label: Text('${story.estimatedReadMinutes} min read'),
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    tooltip: _isSpeaking ? 'Stop Audio' : 'Listen to Story',
                    onPressed: _toggleSpeech,
                    icon: Icon(_isSpeaking ? Icons.stop_rounded : Icons.volume_up_rounded),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Save Story',
                    onPressed: _saveCurrentStory,
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                story.title,
                style: TextStyle(color: c.text, fontSize: 22, fontWeight: FontWeight.bold, height: 1.3),
              ),
              const SizedBox(height: 8),
              Text(story.summary, style: TextStyle(color: c.muted, fontSize: 14, height: 1.5)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _readingProgress,
                        minHeight: 7,
                        color: _purpleAccent,
                        backgroundColor: c.border,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${(_readingProgress * 100).round()}%', style: TextStyle(color: c.muted, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Story sections
        ...story.sections.map((section) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: c.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            section.heading,
                            style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (section.pageReference != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _indigoAccent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Page ${section.pageReference}',
                              style: const TextStyle(color: _indigoAccent, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      section.content,
                      style: TextStyle(color: c.text, fontSize: 15, height: 1.65),
                    ),
                    if (section.interactivePrompt != null && section.interactivePrompt!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _purpleAccent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _purpleAccent.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb_outline_rounded, color: _purpleAccent, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                section.interactivePrompt!,
                                style: TextStyle(color: c.text, fontSize: 13, fontStyle: FontStyle.italic),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            )),

        // Highlighted concepts & definitions
        if (story.concepts.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: c.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Key Concepts & Definitions', style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                ...story.concepts.map((concept) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _purpleAccent.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    concept.term,
                                    style: const TextStyle(color: _purpleAccent, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                if (concept.pageReference != null)
                                  Text(
                                    'p. ${concept.pageReference}',
                                    style: TextStyle(color: c.muted, fontSize: 12),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(concept.definition, style: TextStyle(color: c.text, fontSize: 14)),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),
        // Follow-up questions
        _buildFollowUpCard(c),
        const SizedBox(height: 16),
        // Quiz generator
        _buildQuizCard(c),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildFollowUpCard(AppColors c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ask a Follow-Up Question', style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _followUpController,
                  decoration: InputDecoration(
                    hintText: 'Ask anything about this story...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onSubmitted: (_) => _askFollowUp(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _loadingFollowUp ? null : _askFollowUp,
                style: FilledButton.styleFrom(backgroundColor: _purpleAccent),
                child: _loadingFollowUp
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
          if (_followUps.isNotEmpty) ...[
            const SizedBox(height: 14),
            ..._followUps.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Q: ${item.question}', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(item.answer, style: TextStyle(color: c.text, height: 1.5)),
                        if (item.pageReferences.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Sources: ${item.pageReferences.map((p) => 'Page $p').join(', ')}',
                            style: const TextStyle(color: _indigoAccent, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildQuizCard(AppColors c) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Story Quiz', style: TextStyle(color: c.text, fontSize: 17, fontWeight: FontWeight.w700)),
              ),
              FilledButton.icon(
                onPressed: _loadingQuiz ? null : _generateQuiz,
                style: FilledButton.styleFrom(backgroundColor: _indigoAccent),
                icon: const Icon(Icons.quiz_outlined, size: 18),
                label: Text(_loadingQuiz ? 'Generating...' : 'Generate Quiz'),
              ),
            ],
          ),
          if (_quizQuestions.isNotEmpty) ...[
            const SizedBox(height: 14),
            ...List.generate(_quizQuestions.length, (i) {
              final q = _quizQuestions[i];
              final selected = _quizAnswers[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${i + 1}. ${q.question}', style: TextStyle(color: c.text, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    ...q.options.map((opt) {
                      final isSelected = selected == opt;
                      final isCorrect = opt == q.correctAnswer;
                      Color? tileColor;
                      if (selected != null) {
                        if (isCorrect) {
                          tileColor = c.success.withValues(alpha: 0.15);
                        } else if (isSelected) {
                          tileColor = c.error.withValues(alpha: 0.15);
                        }
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ListTile(
                          tileColor: tileColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: isSelected ? _purpleAccent : c.border),
                          ),
                          title: Text(opt, style: TextStyle(color: c.text, fontSize: 14)),
                          onTap: selected == null ? () => setState(() => _quizAnswers[i] = opt) : null,
                        ),
                      );
                    }),
                    if (selected != null && q.explanation.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(q.explanation, style: TextStyle(color: c.muted, fontSize: 12)),
                      ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _HoverStoryStyleChip extends StatefulWidget {
  final String label;
  final bool selected;
  final Color accent;
  final AppColors c;
  final VoidCallback onTap;

  const _HoverStoryStyleChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.c,
    required this.onTap,
  });

  @override
  State<_HoverStoryStyleChip> createState() => _HoverStoryStyleChipState();
}

class _HoverStoryStyleChipState extends State<_HoverStoryStyleChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final selected = widget.selected;
    final accent = widget.accent;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 170),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.18)
                : (_hovered ? accent.withValues(alpha: 0.12) : c.card),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected || _hovered ? accent : c.border,
              width: _hovered && !selected ? 1.3 : 1.0,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.20),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                Icon(Icons.check_rounded, size: 15, color: accent),
                const SizedBox(width: 6),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 13,
                  color: selected || _hovered ? accent : c.text,
                  fontWeight:
                      selected || _hovered ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
