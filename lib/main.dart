import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'core/constants.dart';
import 'core/kiosk_state.dart';
import 'core/intent_handler.dart';
import 'voice/web_speech_service.dart';
import 'voice/web_tts_service.dart';
import 'screens/idle_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/events_screen.dart';
import 'screens/location_screen.dart';
import 'screens/about_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => KioskState()),
        ChangeNotifierProvider(create: (_) => WebSpeechService()),
        ChangeNotifierProvider(create: (_) => WebTtsService()),
      ],
      child: MaterialApp(
        title: 'AI Voice Kiosk - Web',
        theme: ThemeData(
          primarySwatch: Colors.green,
          fontFamily: 'Roboto',
        ),
        debugShowCheckedModeBanner: false,
        home: const KioskHome(),
      ),
    );
  }
}

class KioskHome extends StatefulWidget {
  const KioskHome({Key? key}) : super(key: key);

  @override
  State<KioskHome> createState() => _KioskHomeState();
}

class _KioskHomeState extends State<KioskHome> {
  late IntentHandler _intentHandler;
  bool _isInitialized = false;
  bool _voiceAvailable = false;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  Future<void> _initializeServices() async {
    final kioskState = Provider.of<KioskState>(context, listen: false);
    _intentHandler = IntentHandler(kioskState);

    print('🚀 Initializing Web Kiosk...');

    // Initialize Web TTS
    try {
      final ttsService = Provider.of<WebTtsService>(context, listen: false);
      await ttsService.initialize();
      print('✅ Web TTS initialized');
    } catch (e) {
      print('⚠️ TTS error: $e');
    }

    // Initialize Web Speech Recognition
    try {
      final speechService = Provider.of<WebSpeechService>(context, listen: false);
      await speechService.initialize();
      
      if (speechService.isAvailable) {
        print('✅ Web Speech API available');
        _voiceAvailable = true;
        
        // Start listening immediately
        await _startVoiceRecognition();
        
        kioskState.setStatusMessage('Listening... Say something!');
      } else {
        print('❌ Web Speech API not available');
        _voiceAvailable = false;
        kioskState.setStatusMessage('Voice not available - Please use Chrome or Chromium');
      }
    } catch (e) {
      print('❌ Speech init error: $e');
      _voiceAvailable = false;
      final kioskState = Provider.of<KioskState>(context, listen: false);
      kioskState.setStatusMessage('Voice error - Try reloading page');
    }

    setState(() { _isInitialized = true; });
  }

  Future<void> _startVoiceRecognition() async {
    final speechService = Provider.of<WebSpeechService>(context, listen: false);
    final kioskState = Provider.of<KioskState>(context, listen: false);

    if (!speechService.isAvailable) {
      print('❌ Cannot start - speech not available');
      return;
    }

    print('🎤 Starting continuous voice recognition...');
    kioskState.setListening(true);

    await speechService.startListening((String command) {
      print('🎤 Command received: "$command"');
      _handleVoiceCommand(command);
    });
  }

  Future<void> _handleVoiceCommand(String command) async {
    final kioskState = Provider.of<KioskState>(context, listen: false);
    
    print('📝 Processing command: "$command"');
    kioskState.setLastCommand(command);
    
    await _intentHandler.processCommand(command);
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return Scaffold(
        backgroundColor: AppConstants.backgroundColor,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: AppConstants.primaryGreen),
              const SizedBox(height: 20),
              Text(
                'Initializing Voice Kiosk...',
                style: AppConstants.titleStyle,
              ),
              const SizedBox(height: 10),
              Text(
                'Please allow microphone access when prompted',
                style: AppConstants.bodyStyle.copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Consumer<KioskState>(
      builder: (context, kioskState, child) {
        Widget screen;
        switch (kioskState.currentScreen) {
          case KioskScreen.idle:
            screen = const IdleScreen();
            break;
          case KioskScreen.schedule:
            screen = const ScheduleScreen();
            break;
          case KioskScreen.events:
            screen = const EventsScreen();
            break;
          case KioskScreen.location:
            screen = const LocationScreen();
            break;
          case KioskScreen.about:
            screen = const AboutScreen();
            break;
        }
        
        return Stack(
          children: [
            screen,
            
            // Voice indicator overlay (top right)
            if (_voiceAvailable)
              Positioned(
                top: 16,
                right: 16,
                child: Consumer<WebSpeechService>(
                  builder: (context, speechService, child) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: speechService.isListening 
                          ? AppConstants.primaryGreen.withOpacity(0.9)
                          : Colors.grey.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            speechService.isListening ? Icons.mic : Icons.mic_off,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            speechService.isListening ? 'Live' : 'Off',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    // Stop voice recognition
    final speechService = Provider.of<WebSpeechService>(context, listen: false);
    speechService.stopListening();
    
    super.dispose();
  }
}