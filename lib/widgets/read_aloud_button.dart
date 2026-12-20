import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../theme/app_theme.dart';

/// "Read answer aloud" speaker button using `flutter_tts` with play/stop.
class ReadAloudButton extends StatefulWidget {
  final String text;
  final String language; // e.g. 'en-US' or 'ur-PK'

  const ReadAloudButton({
    super.key,
    required this.text,
    this.language = 'en-US',
  });

  @override
  State<ReadAloudButton> createState() => _ReadAloudButtonState();
}

class _ReadAloudButtonState extends State<ReadAloudButton> {
  final FlutterTts _tts = FlutterTts();
  bool _isSpeaking = false;

  @override
  void initState() {
    super.initState();
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  Future<void> _toggleSpeak() async {
    if (_isSpeaking) {
      await _tts.stop();
      if (mounted) setState(() => _isSpeaking = false);
      return;
    }

    await _tts.setLanguage(widget.language);
    setState(() => _isSpeaking = true);
    await _tts.speak(widget.text);
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _isSpeaking ? 'Stop reading' : 'Read answer aloud',
      child: IconButton(
        onPressed: _toggleSpeak,
        icon: Icon(
          _isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
          size: 18,
        ),
        color: _isSpeaking ? AppTheme.primaryOrange : AppTheme.textSecondary,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
