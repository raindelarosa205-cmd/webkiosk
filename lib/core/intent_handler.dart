import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/constants.dart';
import '../core/kiosk_state.dart';

class IntentHandler {
  final KioskState kioskState;

  IntentHandler(this.kioskState);

  // ── SHORT spoken format → full section code ────────────────
  static const Map<String, String> _shortToSection = {
    'bsit three one'   : 'BSIT 3-Y1-1',
    'bsit three two'   : 'BSIT 3-Y1-2',
    'bsit two one'     : 'BSIT 2-Y1-1',
    'bsit two two'     : 'BSIT 2-Y1-2',
    'bsit one one'     : 'BSIT 1-Y1-1',
    'bsit one two'     : 'BSIT 1-Y1-2',
    'bscs three one'   : 'BSCS 3-Y1-1',
    'bscs three two'   : 'BSCS 3-Y1-2',
    'bscs two one'     : 'BSCS 2-Y1-1',
    'bscs two two'     : 'BSCS 2-Y1-2',
    'bscs one one'     : 'BSCS 1-Y1-1',
    'bscs one two'     : 'BSCS 1-Y1-2',
    'bseced three'     : 'BSECED 3-Y1-1',
    'bseced two'       : 'BSECED 2-Y1-1',
    'bseced one'       : 'BSECED 1-Y1-1',
  };

  static const Map<String, String> _spokenToClassroom = {
    'classroom one'   : 'CL1',
    'classroom two'   : 'CL2',
    'classroom three' : 'CL3',
    'classroom four'  : 'CL4',
    'classroom five'  : 'CL5',
    'classroom six'   : 'CL6',
    'mac lab'         : 'MAC LAB',
  };

  Future<void> processCommand(String command) async {
    final lower = command.toLowerCase().trim();
    print('🎤 Processing: "$lower"');
    print('📍 Current screen: ${kioskState.currentScreen}');
    print('📦 Current data: ${kioskState.currentData}');

    // ═══════════════════════════════════════════════════════════
    // EXIT - always goes back to IDLE/HOME
    // ═══════════════════════════════════════════════════════════
    if (lower == 'exit') {
      print('🚪 Exit to idle');
      kioskState.returnToIdle();
      return;
    }

    // ═══════════════════════════════════════════════════════════
    // BACK - context-sensitive navigation
    // ═══════════════════════════════════════════════════════════
    if (lower == 'back') {
      print('⬅️ BACK command detected!');
      print('📍 Screen: ${kioskState.currentScreen}');
      
      if (kioskState.currentScreen == KioskScreen.schedule) {
        print('🔍 In schedule screen');
        print('📦 Data showList: ${kioskState.currentData?['showList']}');
        
        // If viewing specific section table, go back to list
        if (kioskState.currentData?['showList'] != true) {
          print('✅ Returning to schedule list...');
          await _handleSchedule('schedule'); // Show list
          return;
        } else {
          print('✅ Already in list, going to idle...');
          kioskState.returnToIdle();
          return;
        }
      }
      
      if (kioskState.currentScreen == KioskScreen.about) {
        print('🔍 In about screen');
        if (kioskState.currentData?['topic'] != null) {
          print('✅ Returning to about menu...');
          await _handleAbout('about');
          return;
        } else {
          print('✅ Already in menu, going to idle...');
          kioskState.returnToIdle();
          return;
        }
      }
      
      // For other screens
      print('✅ Default: going to idle...');
      kioskState.returnToIdle();
      return;
    }

    // ═══════════════════════════════════════════════════════════
    // SCHEDULE SCREEN - allow switching sections
    // ═══════════════════════════════════════════════════════════
    if (kioskState.currentScreen == KioskScreen.schedule) {
      if (_isScheduleIntent(lower)) {
        print('🔄 Switching section in schedule screen...');
        await _handleSchedule(lower);
        return;
      }
      print('⚠️ In schedule – waiting for valid command');
      return;
    }

    // ═══════════════════════════════════════════════════════════
    // ABOUT SCREEN - allow switching topics
    // ═══════════════════════════════════════════════════════════
    if (kioskState.currentScreen == KioskScreen.about) {
      if (_isAboutIntent(lower)) {
        print('🔄 Switching topic in about screen...');
        await _handleAbout(lower);
        return;
      }
      print('⚠️ In about – waiting for valid command');
      return;
    }

    // ═══════════════════════════════════════════════════════════
    // OTHER SCREENS - only exit works
    // ═══════════════════════════════════════════════════════════
    if (kioskState.currentScreen != KioskScreen.idle) {
      print('⚠️ In ${kioskState.currentScreen.name} – say "exit" to go home');
      return;
    }

    // ═══════════════════════════════════════════════════════════
    // ROUTE FROM IDLE SCREEN
    // ═══════════════════════════════════════════════════════════
    if (_isScheduleIntent(lower))      await _handleSchedule(lower);
    else if (_isEventsIntent(lower))   await _handleEvents();
    else if (_isLocationIntent(lower)) await _handleLocation(lower);
    else if (_isAboutIntent(lower))    await _handleAbout(lower);
    else {
      print('❓ Unknown: "$lower"');
      kioskState.setStatusMessage('Sorry, I didn\'t understand that.');
    }
  }

  bool _isScheduleIntent(String c) => c == 'schedule' || c.contains('bsit') || c.contains('bscs') || c.contains('bseced');
  bool _isEventsIntent(String c) => c.contains('event');
  bool _isLocationIntent(String c) => c.contains('classroom') || c == 'location' || c.contains('mac lab');
  bool _isAboutIntent(String c) {
    return c.contains('about') || 
           c.contains('dean') || 
           c.contains('vision') || 
           c.contains('mission') ||
           c.contains('core values') ||
           c.contains('information');
  }

  Future<void> _handleSchedule(String command) async {
    try {
      print('📅 Handle schedule called with: "$command"');
      
      final String jsonString = await rootBundle.loadString('assets/data/schedules.json');
      final Map<String, dynamic> data = json.decode(jsonString);
      final List schedules = data['schedules'];

      final section = _extractSection(command);
      print('🔍 Extracted section: $section');

      if (section == null) {
        print('📋 No section found – showing list');
        kioskState.setCurrentData({'showList': true, 'schedules': schedules});
        kioskState.setScreen(KioskScreen.schedule);
        kioskState.setStatusMessage('Say a section or "back" to go home');
        print('✅ Set to list view - showList: ${kioskState.currentData?['showList']}');
        return;
      }

      final match = schedules.firstWhere(
        (s) => s['section'].toString() == section,
        orElse: () => null,
      );

      if (match != null) {
        print('✅ Found section: ${match["section"]}');
        // Create new data WITHOUT showList flag (or explicitly set to false)
        final tableData = Map<String, dynamic>.from(match);
        tableData.remove('showList'); // Remove the flag completely
        
        kioskState.setCurrentData(tableData);
        kioskState.setScreen(KioskScreen.schedule);
        kioskState.setStatusMessage('Showing ${match["section"]} - say "back" for list');
        print('✅ Set to table view - showList: ${kioskState.currentData?['showList']}');
      } else {
        print('❌ Section not found: $section');
        kioskState.setStatusMessage('Section not found: $section');
      }
    } catch (e) {
      print('❌ Schedule error: $e');
      kioskState.setStatusMessage('Error loading schedule');
    }
  }

  String? _extractSection(String command) {
    for (final entry in _shortToSection.entries) {
      if (command.contains(entry.key)) {
        print('✅ Matched short: "${entry.key}" → ${entry.value}');
        return entry.value;
      }
    }
    return null;
  }

  Future<void> _handleEvents() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/events.json');
      final Map<String, dynamic> data = json.decode(jsonString);
      kioskState.setCurrentData(data);
      kioskState.setScreen(KioskScreen.events);
      kioskState.setStatusMessage('Showing campus events - say "exit" to go home');
      print('✅ Events loaded');
    } catch (e) {
      print('❌ Events error: $e');
    }
  }

  Future<void> _handleLocation(String command) async {
    final classroom = _extractClassroom(command);
    if (classroom != null) {
      kioskState.setCurrentData({'classroom': classroom});
      kioskState.setScreen(KioskScreen.location);
      kioskState.setStatusMessage('Showing $classroom - say "exit" to go home');
      print('✅ Location: $classroom');
    } else {
      kioskState.setCurrentData({'classroom': ''});
      kioskState.setScreen(KioskScreen.location);
      kioskState.setStatusMessage('Showing map - say "exit" to go home');
      print('✅ General map');
    }
  }

  String? _extractClassroom(String command) {
    for (final entry in _spokenToClassroom.entries) {
      if (command.contains(entry.key)) {
        print('✅ Classroom: ${entry.value}');
        return entry.value;
      }
    }
    return null;
  }

  Future<void> _handleAbout(String command) async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/about.json');
      final Map<String, dynamic> aboutData = json.decode(jsonString);
      
      final topic = _extractAboutTopic(command);
      
      if (topic == null) {
        kioskState.setCurrentData(aboutData);
        kioskState.setScreen(KioskScreen.about);
        kioskState.setStatusMessage('About OLFU - say a topic or "back" to go home');
        print('✅ About main menu');
        return;
      }

      final data = Map<String, dynamic>.from(aboutData);
      data['topic'] = topic;
      
      kioskState.setCurrentData(data);
      kioskState.setScreen(KioskScreen.about);
      kioskState.setStatusMessage('${_getTopicDisplayName(topic)} - say "back" for menu');
      print('✅ About topic: $topic');
      
    } catch (e) {
      print('❌ About error: $e');
      kioskState.setStatusMessage('Error loading information');
    }
  }

  String? _extractAboutTopic(String command) {
    if (command.contains('dean of administrator') || command.contains('dean administrator')) {
      return 'dean_admin';
    }
    if (command.contains('dean of bsit') || command.contains('dean bsit') || command.contains('dean of bscs')) {
      return 'dean_bsit';
    }
    if (command.contains('vision mission') || command.contains('vision and mission')) {
      return 'vision_mission';
    }
    if (command.contains('core values')) {
      return 'core_values';
    }
    return null;
  }

  String _getTopicDisplayName(String topic) {
    switch (topic) {
      case 'dean_admin': return 'Dean of Administrator';
      case 'dean_bsit': return 'Dean of BSIT and BSCS';
      case 'vision_mission': return 'Vision & Mission';
      case 'core_values': return 'Core Values';
      default: return 'About OLFU';
    }
  }
}