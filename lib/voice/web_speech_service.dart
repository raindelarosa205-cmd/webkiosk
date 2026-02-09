import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;

class WebSpeechService extends ChangeNotifier {
  html.SpeechRecognition? _recognition;
  bool _isAvailable = false;
  bool _isListening = false;
  String _lastWords = '';
  String _error = '';
  StreamController<String>? _resultController;
  Timer? _restartTimer;
  bool _shouldBeListening = false; // Track desired state

  bool get isAvailable => _isAvailable;
  bool get isListening => _isListening;
  String get lastWords => _lastWords;
  String get error => _error;

  Future<void> initialize() async {
    try {
      print('🎤 [WebSpeech] Initializing...');
      
      try {
        _recognition = html.SpeechRecognition();
        _recognition!.continuous = true;
        _recognition!.interimResults = false; // Changed to false - more stable on Chromium
        _recognition!.lang = 'en-US';
        _recognition!.maxAlternatives = 1;
        
        _isAvailable = true;
        print('✅ [WebSpeech] Initialized successfully');
      } catch (e) {
        print('❌ [WebSpeech] Browser does not support Web Speech API: $e');
        _isAvailable = false;
      }
      
      notifyListeners();
    } catch (e) {
      print('❌ [WebSpeech] Init error: $e');
      _error = 'Init failed: $e';
      _isAvailable = false;
      notifyListeners();
    }
  }

  Future<void> startListening(Function(String) onResult) async {
    if (!_isAvailable || _recognition == null) {
      print('❌ [WebSpeech] Cannot start - not available');
      return;
    }

    if (_isListening) {
      print('⚠️ [WebSpeech] Already listening');
      return;
    }

    try {
      _shouldBeListening = true; // Mark that we want to be listening
      _lastWords = '';
      _error = '';
      _resultController = StreamController<String>.broadcast();

      print('🎤 [WebSpeech] Starting to listen...');

      // Setup result handler
      _recognition!.onResult.listen((html.SpeechRecognitionEvent event) {
        print('🔥 [WebSpeech] onResult triggered');
        
        try {
          final results = event.results;
          if (results == null) {
            print('⚠️ [WebSpeech] Results is NULL');
            return;
          }
          
          final resultIndex = event.resultIndex ?? 0;
          final length = js_util.getProperty(results, 'length') as int;
          
          for (var i = resultIndex; i < length; i++) {
            final result = js_util.callMethod(results, 'item', [i]);
            
            if (result == null) continue;
            
            final numAlternatives = js_util.getProperty(result, 'length') as int;
            if (numAlternatives == 0) continue;
            
            final alternative = js_util.callMethod(result, 'item', [0]);
            if (alternative == null) continue;
            
            final transcript = js_util.getProperty(alternative, 'transcript') as String? ?? '';
            final isFinal = js_util.getProperty(result, 'isFinal') as bool? ?? false;
            
            _lastWords = transcript.trim();
            print('🎤 [WebSpeech] ${isFinal ? "✅ FINAL" : "⏳ INTERIM"}: "$_lastWords"');
            
            if (isFinal && _lastWords.isNotEmpty) {
              print('🎉 [WebSpeech] Calling callback: "$_lastWords"');
              onResult(_lastWords);
              _resultController?.add(_lastWords);
            }
            notifyListeners();
          }
          
        } catch (e) {
          print('❌ [WebSpeech] Error in onResult: $e');
        }
      });

      // Start handler
      _recognition!.onStart.listen((_) {
        print('🎤 [WebSpeech] ✅ Recognition started!');
        _isListening = true;
        notifyListeners();
      });

      // Sound detection
      _recognition!.onSoundStart.listen((_) {
        print('🔊 [WebSpeech] Sound detected!');
      });

      _recognition!.onSpeechStart.listen((_) {
        print('🗣️ [WebSpeech] Speech detected!');
      });

      _recognition!.onSpeechEnd.listen((_) {
        print('🗣️ [WebSpeech] Speech ended');
      });

      // End handler with auto-restart
      _recognition!.onEnd.listen((_) {
        print('🎤 [WebSpeech] Recognition ended');
        _isListening = false;
        notifyListeners();
        
        // Auto-restart if we should still be listening
        if (_shouldBeListening) {
          print('🔄 [WebSpeech] Auto-restarting in 500ms...');
          _restartTimer?.cancel();
          _restartTimer = Timer(const Duration(milliseconds: 500), () {
            if (_shouldBeListening && !_isListening) {
              _actuallyStartListening();
            }
          });
        }
      });

      // Error handler
      _recognition!.onError.listen((html.SpeechRecognitionError event) {
        print('❌ [WebSpeech] Error: ${event.error} - ${event.message}');
        _error = '${event.error}: ${event.message}';
        
        // Only restart on certain errors
        if (event.error == 'aborted' || event.error == 'network') {
          print('🔄 [WebSpeech] Recoverable error, will restart...');
        }
        
        notifyListeners();
      });

      _actuallyStartListening();

    } catch (e) {
      print('❌ [WebSpeech] Listen error: $e');
      _error = 'Listen failed: $e';
      _isListening = false;
      _shouldBeListening = false;
      notifyListeners();
    }
  }

  void _actuallyStartListening() {
    try {
      _recognition?.start();
      print('🎤 [WebSpeech] start() called');
    } catch (e) {
      print('❌ [WebSpeech] start() error: $e');
      // Chromium sometimes throws error if already starting
      if (!e.toString().contains('already started')) {
        _shouldBeListening = false;
      }
    }
  }

  void stopListening() {
    _shouldBeListening = false; // Mark that we don't want to listen anymore
    _restartTimer?.cancel();
    
    if (_recognition != null && _isListening) {
      try {
        _recognition!.stop();
        _isListening = false;
        print('🎤 [WebSpeech] Stopped');
        notifyListeners();
      } catch (e) {
        print('❌ [WebSpeech] Stop error: $e');
      }
    }
  }

  void cancel() {
    _shouldBeListening = false;
    _restartTimer?.cancel();
    
    if (_recognition != null && _isListening) {
      try {
        _recognition!.abort();
        _isListening = false;
        _lastWords = '';
        print('🎤 [WebSpeech] Cancelled');
        notifyListeners();
      } catch (e) {
        print('❌ [WebSpeech] Cancel error: $e');
      }
    }
  }

  @override
  void dispose() {
    stopListening();
    _restartTimer?.cancel();
    _resultController?.close();
    super.dispose();
  }
}