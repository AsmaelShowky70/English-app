import 'package:dio/dio.dart';
import 'package:english_app/core/constants/api_constants.dart';
import 'package:english_app/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = true;
  String _email = '';
  String _level = '';
  String _interest = '';
  int? _selectedLevel;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await dio.get('${ApiConstants.baseUrl}/users/me');
      final data = response.data;

      setState(() {
        _nameController.text = data['name'];
        _email = data['email'];
        _level = _getLevelString(data['englishLevel']);
        _interest = _getInterestString(data['interest']);
        _selectedLevel = _parseLevelToInt(data['englishLevel']);
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  String _getLevelString(dynamic level) {
    if (level is String) {
      switch (level.toLowerCase()) {
        case 'beginner':
          return 'Beginner';
        case 'intermediate':
          return 'Intermediate';
        case 'advanced':
          return 'Advanced';
      }
    }

    if (level is int) {
      switch (level) {
        case 0:
          return 'Beginner';
        case 1:
          return 'Intermediate';
        case 2:
          return 'Advanced';
      }
    }

    final parsed = int.tryParse(level?.toString() ?? '');
    if (parsed != null) {
      return _getLevelString(parsed);
    }

    return 'Unknown';
  }

  String _getInterestString(dynamic interest) {
    if (interest is String) {
      switch (interest.toLowerCase()) {
        case 'programming':
          return 'Programming';
        case 'medicine':
          return 'Medicine';
        case 'sports':
          return 'Sports';
        case 'study':
          return 'Study';
      }
    }

    if (interest is int) {
      switch (interest) {
        case 0:
          return 'Programming';
        case 1:
          return 'Medicine';
        case 2:
          return 'Sports';
        case 3:
          return 'Study';
      }
    }

    final parsed = int.tryParse(interest?.toString() ?? '');
    if (parsed != null) {
      return _getInterestString(parsed);
    }

    return 'Unknown';
  }

  int? _parseLevelToInt(dynamic level) {
    if (level is int && level >= 0 && level <= 2) return level;

    if (level is String) {
      switch (level.toLowerCase()) {
        case 'beginner':
          return 0;
        case 'intermediate':
          return 1;
        case 'advanced':
          return 2;
      }
    }

    final parsed = int.tryParse(level?.toString() ?? '');
    if (parsed != null && parsed >= 0 && parsed <= 2) return parsed;
    return null;
  }

  Future<void> _updateProfile() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      await dio.put(
        '${ApiConstants.baseUrl}/users/me',
        data: {
          'name': _nameController.text,
          'englishLevel': _selectedLevel,
          'newPassword': _passwordController.text.isNotEmpty
              ? _passwordController.text
              : null,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile Updated!')));
        _passwordController.clear();
        _level = _getLevelString(_selectedLevel);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.grey,
                    child: Icon(Icons.person, size: 50, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _email,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  Chip(label: Text('Level: $_level')),
                  Chip(label: Text('Interest: $_interest')),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _selectedLevel,
                    decoration: const InputDecoration(
                      labelText: 'English Level',
                      prefixIcon: Icon(Icons.trending_up),
                    ),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('Beginner')),
                      DropdownMenuItem(value: 1, child: Text('Intermediate')),
                      DropdownMenuItem(value: 2, child: Text('Advanced')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedLevel = value;
                        _level = _getLevelString(value);
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'New Password (Optional)',
                      prefixIcon: Icon(Icons.lock),
                      hintText: 'Leave empty to keep current',
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _updateProfile,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text('Save Changes'),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: _logout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text('Logout'),
                  ),
                ],
              ),
            ),
    );
  }
}
