import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Abstract interface for speech-to-text so it can be mocked in tests.
abstract class VoiceInputService {
  Future<bool> startListening({
    required String localeId,
    required ValueChanged<String> onPartialResult,
    required ValueChanged<String> onFinalResult,
    required ValueChanged<String> onError,
  });
  Future<void> stopListening();
  void dispose();
}

/// Abstract interface for text-to-speech so it can be mocked in tests.
abstract class VoiceOutputService {
  Future<void> speak(String text, {String language = 'en-US'});
  Future<void> stop();
  void dispose();
}

/// Real `speech_to_text` implementation (initializes once).
class SpeechToTextService implements VoiceInputService {
  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;

  @override
  Future<bool> startListening({
    required String localeId,
    required ValueChanged<String> onPartialResult,
    required ValueChanged<String> onFinalResult,
    required ValueChanged<String> onError,
  }) async {
    if (!kIsWeb) {
      final status = await Permission.microphone.request();
      if (status.isPermanentlyDenied) {
        onError('Microphone permission permanently denied. Enable it in Settings.');
        await openAppSettings();
        return false;
      }
      if (!status.isGranted) {
        onError('Microphone permission is required for voice input.');
        return false;
      }
    }

    if (!_initialized) {
      _initialized = await _speech.initialize(
        onError: (err) => onError(err.errorMsg),
      );
    }
    if (!_initialized) {
      onError('Speech recognition is not supported on this device/browser.');
      return false;
    }

    final locales = await _speech.locales();
    final hasLocale = locales.any((l) => l.localeId == localeId);
    final chosen = hasLocale ? localeId : 'en_US';

    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: chosen,
        listenMode: ListenMode.confirmation,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (result) {
        if (result.finalResult) {
          onFinalResult(result.recognizedWords);
        } else {
          onPartialResult(result.recognizedWords);
        }
      },
    );
    return true;
  }

  @override
  Future<void> stopListening() => _speech.stop();

  @override
  void dispose() {
    _speech.cancel();
  }
}

/// Shared `flutter_tts` implementation (stops previous speech before starting).
class FlutterTtsService implements VoiceOutputService {
  final FlutterTts _tts = FlutterTts();

  /// Strips markdown symbols and `[1]` citation markers before speaking.
  static String stripForSpeech(String raw) {
    return raw
        .replaceAll(RegExp(r'\[\d+\]'), '')
        .replaceAll(RegExp(r'[*_`#>]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  Future<void> speak(String text, {String language = 'en-US'}) async {
    await _tts.stop();
    final clean = stripForSpeech(text);
    if (clean.isEmpty) return;
    await _tts.setLanguage(language);
    await _tts.speak(clean);
  }

  @override
  Future<void> stop() => _tts.stop();

  @override
  void dispose() {
    _tts.stop();
  }
}
