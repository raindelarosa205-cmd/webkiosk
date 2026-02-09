import 'package:flutter/foundation.dart';
import 'dart:html' as html;

class WebTtsService extends ChangeNotifier {
  bool _isSpeaking = false;
  bool _isAvailable = false;

  bool get isSpeaking => _isSpeaking;
  bool get isAvailable => _isAvailable;

  Future<void> initialize() async {
    try {
      print('🔊 [WebTTS] Initializing...');
      
      // Check if Speech Synthesis is available
      if (html.window.speechSynthesis != null) {
        _isAvailable = true;
        print('✅ [WebTTS] Initialized successfully');
      } else {
        _isAvailable = false;
        print('❌ [WebTTS] Speech Synthesis not available');
      }
      
      notifyListeners();
    } catch (e) {
      print('❌ [WebTTS] Init error: $e');
      _isAvailable = false;
      notifyListeners();
    }
  }

  Future<void> speak(String text) async {
    if (text.isEmpty || !_isAvailable) return;

    try {
      print('🔊 [WebTTS] Speaking: $text');
      
      final utterance = html.SpeechSynthesisUtterance(text);
      utterance.lang = 'en-US';
      utterance.rate = 1.0;
      utterance.pitch = 1.0;
      utterance.volume = 1.0;
      
      utterance.onStart.listen((_) {
        _isSpeaking = true;
        print('🔊 TTS started');
        notifyListeners();
      });
      
      utterance.onEnd.listen((_) {
        _isSpeaking = false;
        print('🔊 TTS completed');
        notifyListeners();
      });
      
      utterance.onError.listen((event) {
        print('❌ TTS error: $event');
        _isSpeaking = false;
        notifyListeners();
      });
      
      html.window.speechSynthesis!.speak(utterance);
      
    } catch (e) {
      print('❌ [WebTTS] Speak error: $e');
      _isSpeaking = false;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    if (_isSpeaking && _isAvailable) {
      try {
        html.window.speechSynthesis!.cancel();
        _isSpeaking = false;
        print('🔊 [WebTTS] Stopped');
        notifyListeners();
      } catch (e) {
        print('❌ [WebTTS] Stop error: $e');
      }
    }
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}