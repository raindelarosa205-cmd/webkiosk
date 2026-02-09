import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter/services.dart';

class AboutScreen extends StatefulWidget {
  final String? initialTab;
  
  const AboutScreen({super.key, this.initialTab});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _aboutData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Set initial tab based on voice command
    if (widget.initialTab == 'vision_mission') {
      _tabController.index = 1;
    }
    
    _loadAboutData();
  }

  Future<void> _loadAboutData() async {
    try {
      final String response = await rootBundle.loadString('assets/data/about.json');
      final data = json.decode(response);
      setState(() {
        _aboutData = data;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading about data: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Colors.green,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'About Us',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          tabs: const [
            Tab(text: 'School Info'),
            Tab(text: 'Vision & Mission'),
            Tab(text: 'Leadership'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSchoolInfo(),
          _buildVisionMission(),
          _buildLeadership(),
        ],
      ),
    );
  }

  Widget _buildSchoolInfo() {
    if (_aboutData == null) {
      return const Center(child: Text('No data available'));
    }

    final school = _aboutData!['school'] ?? {};
    final coreValues = _aboutData!['core_values'] as List<dynamic>? ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // School Name
          Center(
            child: Column(
              children: [
                const Icon(
                  Icons.school,
                  size: 80,
                  color: Colors.green,
                ),
                const SizedBox(height: 16),
                Text(
                  school['name'] ?? 'Our Lady of Fatima University',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          
          // Core Values
          const Text(
            'Core Values',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 16),
          ...coreValues.map((value) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 24),
                const SizedBox(width: 12),
                Text(
                  value.toString(),
                  style: const TextStyle(fontSize: 18),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildVisionMission() {
    if (_aboutData == null) {
      return const Center(child: Text('No data available'));
    }

    final vision = _aboutData!['vision'] ?? 'No vision statement available';
    final mission = _aboutData!['mission'] ?? 'No mission statement available';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vision
          _buildVisionMissionCard(
            title: 'Our Vision',
            icon: Icons.visibility,
            content: vision,
            color: Colors.blue,
          ),
          const SizedBox(height: 24),
          
          // Mission
          _buildVisionMissionCard(
            title: 'Our Mission',
            icon: Icons.flag,
            content: mission,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildVisionMissionCard({
    required String title,
    required IconData icon,
    required String content,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            content,
            style: const TextStyle(
              fontSize: 16,
              height: 1.5,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeadership() {
    if (_aboutData == null) {
      return const Center(child: Text('No data available'));
    }

    final deanAdmin = _aboutData!['dean_admin_name'] ?? 'Dr. Juan Dela Cruz';
    final deanBsit = _aboutData!['dean_bsit_name'] ?? 'Dr. Maria Santos';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Text(
            'Our Leadership',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 32),
          
          // Dean of Administration
          _buildLeaderCard(
            name: deanAdmin,
            position: 'Dean of Administration',
            icon: Icons.person,
            color: Colors.blue,
          ),
          const SizedBox(height: 20),
          
          // Dean of BSIT
          _buildLeaderCard(
            name: deanBsit,
            position: 'Dean of BSIT Program',
            icon: Icons.computer,
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderCard({
    required String name,
    required String position,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor: color.withOpacity(0.2),
            child: Icon(icon, size: 50, color: color),
          ),
          const SizedBox(height: 16),
          Text(
            name,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            position,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}