import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:english_app/core/constants/api_constants.dart';
import 'package:english_app/data/datasources/points_remote_datasource.dart';
import 'package:english_app/presentation/screens/store_screen.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String roomName;

  const ChatScreen({super.key, required this.roomId, required this.roomName});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<dynamic> _messages = [];
  bool _isLoading = true;
  bool _isRecording = false;
  int _recordingSeconds = 0;
  Timer? _recordingTimer;
  final AudioRecorder _audioRecorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final PointsRemoteDataSource _pointsDataSource = PointsRemoteDataSource();
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  int _waveFrame = 0;
  String? _currentlyPlayingVoiceUrl;
  Duration _playbackPosition = Duration.zero;
  Duration _playbackDuration = Duration.zero;
  bool _isMicBusy = false;
  bool _hasMicPermission = false;
  String? _currentLocalVoicePath;
  int _balance = 0;

  @override
  void initState() {
    super.initState();
    _setupAudioPlayerListeners();
    _warmupRecorderPermission();
    _fetchBalance();
    _fetchMessages();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    _recordingTimer?.cancel();
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    super.dispose();
  }

  void _setupAudioPlayerListeners() {
    _positionSubscription = _audioPlayer.positionStream.listen((position) {
      if (!mounted || _currentlyPlayingVoiceUrl == null) return;
      setState(() {
        _playbackPosition = position;
      });
    });

    _durationSubscription = _audioPlayer.durationStream.listen((duration) {
      if (!mounted || _currentlyPlayingVoiceUrl == null) return;
      setState(() {
        _playbackDuration = duration ?? Duration.zero;
      });
    });

    _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
      if (!mounted) return;
      if (state.processingState == ProcessingState.completed) {
        setState(() {
          _playbackPosition = Duration.zero;
          _currentlyPlayingVoiceUrl = null;
        });
      }
    });
  }

  Future<void> _warmupRecorderPermission() async {
    try {
      _hasMicPermission = await _audioRecorder.hasPermission();
    } catch (_) {
      _hasMicPermission = false;
    }
  }

  Future<void> _fetchMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      final response = await dio.get(
        '${ApiConstants.baseUrl}/chat/rooms/${widget.roomId}/messages',
      );
      setState(() {
        _messages
          ..clear()
          ..addAll(response.data);
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Future<void> _fetchBalance() async {
    final balance = await _pointsDataSource.getBalance();
    if (!mounted) return;
    setState(() {
      _balance = balance;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({String? text, String? voicePath}) async {
    if (text == null && voicePath == null) return;
    if (text != null && text.isEmpty) return;

    if (text != null) _textController.clear();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      FormData formData;
      if (voicePath != null) {
        formData = FormData.fromMap({
          'roomId': widget.roomId,
          'messageType': 'Voice',
          'audioFile': await MultipartFile.fromFile(
            voicePath,
            filename: 'voice-message.m4a',
          ),
        });
      } else {
        formData = FormData.fromMap({
          'roomId': widget.roomId,
          'messageType': 'Text',
          'content': text,
        });
      }

      final response = await dio.post(
        '${ApiConstants.baseUrl}/chat/messages',
        data: formData,
      );

      if (response.data is List) {
        setState(() {
          _messages.addAll(response.data as List<dynamic>);
        });
      } else {
        await _fetchMessages();
      }

      await _fetchBalance();
      _scrollToBottom();
    } on DioException catch (e) {
      final backendMessage = (e.response?.data is Map<String, dynamic>)
          ? (e.response?.data['message']?.toString() ?? e.message)
          : e.message;

      if (mounted) {
        if ((backendMessage ?? '').contains('Insufficient points')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Insufficient points!'),
              action: SnackBarAction(
                label: 'Buy/Earn',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const StoreScreen()),
                  );
                },
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${backendMessage ?? 'Request failed'}'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  bool _isVoiceMessage(dynamic messageType) {
    if (messageType is int) {
      return messageType == 1;
    }

    if (messageType is String) {
      return messageType.toLowerCase() == 'voice' || messageType == '1';
    }

    return false;
  }

  Future<void> _startRecording() async {
    if (_isRecording || _isMicBusy) return;

    try {
      setState(() {
        _isMicBusy = true;
      });

      if (!_hasMicPermission) {
        _hasMicPermission = await _audioRecorder.hasPermission();
      }

      if (!_hasMicPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('من فضلك فعّل إذن الميكروفون أولاً.')),
          );
        }
        return;
      }

      final directory = await getApplicationDocumentsDirectory();
      final path =
          '${directory.path}/recording_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _audioRecorder.start(const RecordConfig(), path: path);
      _recordingTimer?.cancel();
      if (!mounted) return;
      setState(() {
        _isRecording = true;
        _recordingSeconds = 0;
      });

      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_isRecording) return;
        setState(() {
          _recordingSeconds += 1;
          _waveFrame += 1;
        });
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error recording: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMicBusy = false;
        });
      }
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording || _isMicBusy) return;

    try {
      setState(() {
        _isMicBusy = true;
      });
      final path = await _audioRecorder.stop();
      _recordingTimer?.cancel();
      if (!mounted) return;
      setState(() => _isRecording = false);
      if (path != null) {
        await _sendMessage(voicePath: path);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error stopping: $e')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isMicBusy = false;
        });
      }
    }
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      await _stopRecording();
      return;
    }
    await _startRecording();
  }

  String _formatRecordingTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remaining = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remaining';
  }

  String _formatMessageTime(dynamic value) {
    if (value == null) return '';
    final dt = DateTime.tryParse(value.toString());
    if (dt == null) return '';
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _normalizeVoiceUrl(String url) {
    if (url.trim().isEmpty) return '';
    if (url.startsWith('http')) return url;
    final baseUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    return '$baseUrl$url';
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _playVoice(String url) async {
    try {
      final normalizedUrl = _normalizeVoiceUrl(url);

      if (normalizedUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لا يوجد ملف صوتي لهذه الرسالة.')),
          );
        }
        return;
      }

      if (_currentlyPlayingVoiceUrl == normalizedUrl && _audioPlayer.playing) {
        await _audioPlayer.pause();
        return;
      }

      if (_currentlyPlayingVoiceUrl == normalizedUrl && !_audioPlayer.playing) {
        await _audioPlayer.play();
        return;
      }

      await _audioPlayer.stop();
      if (_currentLocalVoicePath != null) {
        final oldFile = File(_currentLocalVoicePath!);
        if (await oldFile.exists()) {
          await oldFile.delete();
        }
      }

      final dio = Dio();
      final response = await dio.get<List<int>>(
        normalizedUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Audio file is empty.');
      }

      final tempDir = await getTemporaryDirectory();
      final extension = normalizedUrl.toLowerCase().contains('.m4a')
          ? 'm4a'
          : normalizedUrl.toLowerCase().contains('.wav')
          ? 'wav'
          : 'mp3';
      final localPath =
          '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.$extension';
      await File(localPath).writeAsBytes(bytes, flush: true);

      await _audioPlayer.setFilePath(localPath);
      if (!mounted) return;
      setState(() {
        _currentlyPlayingVoiceUrl = normalizedUrl;
        _currentLocalVoicePath = localPath;
        _playbackPosition = Duration.zero;
        _playbackDuration = _audioPlayer.duration ?? Duration.zero;
      });
      await _audioPlayer.play();
    } catch (e) {
      if (mounted) {
        setState(() {
          _currentlyPlayingVoiceUrl = null;
          _currentLocalVoicePath = null;
          _playbackPosition = Duration.zero;
          _playbackDuration = Duration.zero;
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('تعذر تشغيل الصوت: $e')));
      }
    }
  }

  Future<void> _clearRoomMessages() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('بدء محادثة جديدة'),
          content: const Text(
            'هل تريد حذف كل الرسائل في هذه الغرفة والبدء من جديد مع الذكاء الاصطناعي؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف وابدأ من جديد'),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final dio = Dio();
      dio.options.headers['Authorization'] = 'Bearer $token';

      await dio.delete(
        '${ApiConstants.baseUrl}/chat/rooms/${widget.roomId}/messages',
      );

      if (!mounted) return;
      setState(() {
        _messages.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الرسائل وبداية جديدة جاهزة.')),
      );
    } on DioException catch (e) {
      final backendMessage = (e.response?.data is Map<String, dynamic>)
          ? (e.response?.data['message']?.toString() ?? e.message)
          : e.message;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'تعذر حذف الرسائل: ${backendMessage ?? 'Unknown error'}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر حذف الرسائل: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomName),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StoreScreen()),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFE082)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFFFFA000)),
                    const SizedBox(width: 6),
                    Text(
                      '$_balance',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4E342E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final isUser = message['userId'] != null;
                      final isVoice = _isVoiceMessage(message['messageType']);
                      final voiceUrl = _normalizeVoiceUrl(
                        message['voiceUrl']?.toString() ?? '',
                      );
                      final isThisVoicePlaying =
                          isVoice && _currentlyPlayingVoiceUrl == voiceUrl;
                      final timeText = _formatMessageTime(message['createdAt']);

                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 10,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? const Color(0xFFD8E8FF)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x14000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isVoice)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          onTap: () => _playVoice(
                                            message['voiceUrl'] ?? '',
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: isUser
                                                  ? Colors.blue.shade600
                                                  : Colors.deepPurple.shade600,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              isThisVoicePlaying &&
                                                      _audioPlayer.playing
                                                  ? Icons.pause
                                                  : Icons.play_arrow,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Text('Voice message'),
                                          if (isThisVoicePlaying)
                                            SizedBox(
                                              width: 130,
                                              child: LinearProgressIndicator(
                                                value:
                                                    _playbackDuration
                                                            .inMilliseconds >
                                                        0
                                                    ? (_playbackPosition
                                                                  .inMilliseconds /
                                                              _playbackDuration
                                                                  .inMilliseconds)
                                                          .clamp(0.0, 1.0)
                                                    : null,
                                                minHeight: 4,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          if (isThisVoicePlaying)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Text(
                                                '${_formatDuration(_playbackPosition)} / ${_formatDuration(_playbackDuration)}',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade700,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  )
                                else
                                  Text(message['content'] ?? ''),
                                if (timeText.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      timeText,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: _isRecording ? 50 : 0,
            margin: EdgeInsets.fromLTRB(12, _isRecording ? 8 : 0, 12, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEFEF),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFFC9C9)),
            ),
            child: _isRecording
                ? Row(
                    children: [
                      const Icon(Icons.mic, color: Colors.red),
                      const SizedBox(width: 8),
                      const Text(
                        'جاري التسجيل',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      ...List.generate(5, (index) {
                        final base = 6.0 + ((index + _waveFrame) % 3) * 4.0;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          width: 3,
                          height: _isRecording ? base : 4,
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        );
                      }),
                      const Spacer(),
                      Text(
                        _formatRecordingTime(_recordingSeconds),
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  )
                : null,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _textController,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(24)),
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: _isRecording ? Colors.red : Colors.deepPurple,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    tooltip: _isRecording
                        ? 'إيقاف وإرسال التسجيل'
                        : 'بدء تسجيل صوتي',
                    onPressed: _isMicBusy ? null : _toggleRecording,
                    icon: _isMicBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isRecording ? Icons.stop : Icons.mic_none,
                            color: Colors.white,
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.deepPurple),
                  onPressed: _isRecording
                      ? null
                      : () => _sendMessage(text: _textController.text),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.small(
        tooltip: 'بدء جديد',
        onPressed: _clearRoomMessages,
        child: const Icon(Icons.restart_alt_rounded),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
    );
  }
}
