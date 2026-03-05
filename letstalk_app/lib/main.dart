import 'package:flutter/material.dart';
import 'models/lobby_room.dart';
import 'screens/login_screen.dart';
import 'screens/lobby_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/voice_room_screen.dart';
import 'services/nickname_store.dart';
import 'services/room_api.dart';
import 'theme/app_theme.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

void main() {
  runApp(const LetsTalkApp());
}

class LetsTalkApp extends StatelessWidget {
  const LetsTalkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Let's Talk",
      theme: AppTheme.light(),
      debugShowCheckedModeBanner: false,
      home: const RootFlow(),
    );
  }
}

class RootFlow extends StatefulWidget {
  const RootFlow({super.key});

  @override
  State<RootFlow> createState() => _RootFlowState();
}

class _RootFlowState extends State<RootFlow> {
  final NicknameStore _store = NicknameStore();
  final RoomApi _roomApi = RoomApi();
  String? _nickname;
  bool _loading = true;
  LobbyRoom? _activeRoom;
  lk.Room? _liveRoom;

  @override
  void initState() {
    super.initState();
    _loadNickname();
  }

  Future<void> _loadNickname() async {
    final saved = await _store.load();
    setState(() {
      _nickname = saved;
      _loading = false;
    });
  }

  Future<void> _saveNickname(String nickname) async {
    await _store.save(nickname);
    setState(() {
      _nickname = nickname;
    });
  }

  Future<void> _joinRoom(LobbyRoom room) async {
    final nickname = _nickname;
    if (nickname == null || nickname.isEmpty) return;

    final joinResult = await _roomApi.joinRoom(roomId: room.id, nickname: nickname);
    final liveRoom = lk.Room();
    await liveRoom.connect(joinResult.serverUrl, joinResult.token);

    // Microphone is optional — HTTP pages (isSecureContext=false) cannot use getUserMedia.
    // Navigation to VoiceRoomScreen must not be blocked by mic permission failure.
    try {
      await liveRoom.localParticipant?.setMicrophoneEnabled(true);
    } catch (e) {
      debugPrint('[Join] Microphone unavailable (HTTP env or permission denied): $e');
    }

    setState(() {
      _activeRoom = room;
      _liveRoom = liveRoom;
    });
  }

  Future<void> _leaveRoom() async {
    final roomId = _activeRoom?.id;
    final nickname = _nickname;
    try {
      if (roomId != null && nickname != null) {
        await _roomApi.leaveRoom(roomId: roomId, nickname: nickname);
      }
    } catch (_) {}

    await _liveRoom?.disconnect();

    setState(() {
      _activeRoom = null;
      _liveRoom = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SplashScreen();
    }

    if (_nickname == null || _nickname!.isEmpty) {
      return LoginScreen(onSubmit: _saveNickname);
    }

    if (_activeRoom != null && _liveRoom != null) {
      return VoiceRoomScreen(
        room: _activeRoom!,
        liveRoom: _liveRoom!,
        onLeave: _leaveRoom,
      );
    }

    return LobbyScreen(
      nickname: _nickname!,
      onJoinRoom: _joinRoom,
    );
  }
}
