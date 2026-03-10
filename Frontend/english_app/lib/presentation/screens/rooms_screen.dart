import 'package:dio/dio.dart';
import 'package:english_app/core/constants/api_constants.dart';
import 'package:english_app/core/utils/ad_helper.dart';
import 'package:english_app/data/datasources/points_remote_datasource.dart';
import 'package:english_app/presentation/screens/chat_screen.dart';
import 'package:english_app/presentation/screens/profile_screen.dart';
import 'package:english_app/presentation/screens/store_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<dynamic> _rooms = [];
  bool _isLoading = true;
  final PointsRemoteDataSource _pointsDataSource = PointsRemoteDataSource();
  final AdHelper _adHelper = AdHelper();
  int _balance = 0;
  bool _isBannerLoaded = false;

  (IconData, Color, String) _roomMeta(String roomName) {
    final key = roomName.toLowerCase();
    if (key.contains('hr')) {
      return (Icons.badge_outlined, const Color(0xFF1565C0), 'Interview mode');
    }
    if (key.contains('developer')) {
      return (
        Icons.terminal_rounded,
        const Color(0xFF2E7D32),
        'Technical conversation',
      );
    }
    if (key.contains('client')) {
      return (
        Icons.handshake_outlined,
        const Color(0xFF6A1B9A),
        'Business talk',
      );
    }
    if (key.contains('teacher')) {
      return (Icons.school_outlined, const Color(0xFFEF6C00), 'Learning focus');
    }
    if (key.contains('doctor')) {
      return (
        Icons.medical_services_outlined,
        const Color(0xFFAD1457),
        'Medical context',
      );
    }
    if (key.contains('coach')) {
      return (Icons.sports_outlined, const Color(0xFF00897B), 'Coaching style');
    }
    return (
      Icons.chat_bubble_outline_rounded,
      const Color(0xFF455A64),
      'Real-life simulation',
    );
  }

  @override
  void initState() {
    super.initState();
    _fetchBalance();
    _fetchRooms();
    _adHelper.initialize().then((_) {
      if (!mounted) return;
      _adHelper.loadRoomsBannerAd(
        onAdLoaded: () {
          if (!mounted) return;
          setState(() {
            _isBannerLoaded = true;
          });
        },
      );
    });
  }

  Future<void> _fetchBalance() async {
    final balance = await _pointsDataSource.getBalance();
    if (!mounted) return;
    setState(() {
      _balance = balance;
    });
  }

  Future<void> _fetchRooms() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await dio.get('${ApiConstants.baseUrl}/chat/rooms');
      setState(() {
        _rooms = response.data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FF),
      appBar: AppBar(
        title: const Text('Practice Rooms'),
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StoreScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFFFFA000)),
                    const SizedBox(width: 5),
                    Text(
                      '$_balance',
                      style: const TextStyle(
                        color: Color(0xFF4E342E),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.store),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StoreScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: _isBannerLoaded
          ? SafeArea(
              top: false,
              child: Container(
                height: 56,
                alignment: Alignment.center,
                color: Colors.white,
                child: _adHelper.buildRoomsBanner(),
              ),
            )
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchRooms,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0F4C81), Color(0xFF4B7BE5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: Colors.white24,
                          child: Icon(Icons.auto_awesome, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Choose your simulation',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_rooms.length} rooms available for realistic practice',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ..._rooms.map((room) {
                    final roomName = room['name']?.toString() ?? 'Room';
                    final (icon, accent, subtitle) = _roomMeta(roomName);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  roomId: room['id'],
                                  roomName: roomName,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(icon, color: accent),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        roomName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 18,
                                  color: Colors.black38,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F7FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCFE0FF)),
                    ),
                    child: const Text(
                      'تنبيه: الرسالة النصية = 5 نقاط، والرسالة الصوتية = 10 نقاط. يمكنك زيادة النقاط من الإعلانات المكافئة في صفحة المتجر.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF274472),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
