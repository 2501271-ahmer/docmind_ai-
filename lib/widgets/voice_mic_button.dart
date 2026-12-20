import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../theme/app_theme.dart';

/// Pulsing microphone button using `speech_to_text` (supports en_US & ur_PK).
class VoiceMicButton extends StatefulWidget {
  final String localeId; // e.g. 'en_US' or 'ur_PK'
  final bool autoSendOnStop;
  final ValueChanged<String> onTranscript;
  final ValueChanged<String>? onAutoSend;

  const VoiceMicButton({
    super.key,
    this.localeId = 'en_US',
    this.autoSendOnStop = true,
    required this.onTranscript,
    this.onAutoSend,
  });

  @override
  State<VoiceMicButton> createState() => _VoiceMicButtonState();
}

class _VoiceMicButtonState extends State<VoiceMicButton> {
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  String _lastTranscript = '';

  Future<bool> _ensurePermission() async {
    if (kIsWeb) return true; // Browser prompts automatically on HTTPS/localhost.
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required for voice input.'),
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      if (widget.autoSendOnStop && _lastTranscript.trim().isNotEmpty) {
        widget.onAutoSend?.call(_lastTranscript.trim());
      }
      return;
    }

    if (!await _ensurePermission()) return;

    final available = await _speech.initialize(
      onError: (err) {
        if (!mounted) return;
        setState(() => _isListening = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Voice error: ${err.errorMsg}')),
        );
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted && _isListening) {
            setState(() => _isListening = false);
          }
        }
      },
    );

    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Speech recognition is not supported on this device.'),
          ),
        );
      }
      return;
    }

    final locales = await _speech.locales();
    final hasRequested = locales.any((l) => l.localeId == widget.localeId);
    final chosenLocale = hasRequested ? widget.localeId : 'en_US';

    _lastTranscript = '';
    setState(() => _isListening = true);

    await _speech.listen(
      listenOptions: SpeechListenOptions(localeId: chosenLocale),
      onResult: (result) {
        _lastTranscript = result.recognizedWords;
        widget.onTranscript(_lastTranscript);
      },
    );
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final button = Tooltip(
      message: _isListening ? 'Stop listening' : 'Voice question',
      child: IconButton(
        onPressed: _toggleListening,
        icon: Icon(_isListening ? Icons.mic_rounded : Icons.mic_none_rounded),
        color: _isListening ? AppTheme.primaryOrange : AppTheme.textSecondary,
      ),
    );

    if (!_isListening) return button;

    return Container(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.orangeGlow,
      ),
      child: button,
    )
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.15, 1.15),
          duration: 600.ms,
        );
  }
}
