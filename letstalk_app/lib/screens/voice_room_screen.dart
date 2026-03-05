import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/lobby_room.dart';
import '../models/participant.dart';
import '../theme/app_theme.dart';
import '../widgets/participant_tile.dart';
import 'package:livekit_client/livekit_client.dart' as lk;

class ChatMessage {
  final String id;
  final String userName;
  final String text;
  final DateTime timestamp;
  final bool isMe;

  ChatMessage({
    required this.id,
    required this.userName,
    required this.text,
    required this.timestamp,
    required this.isMe,
  });
}

class VoiceRoomScreen extends StatefulWidget {
  final LobbyRoom room;
  final lk.Room liveRoom;
  final VoidCallback onLeave;

  const VoiceRoomScreen({
    super.key,
    required this.room,
    required this.liveRoom,
    required this.onLeave,
  });

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  bool _isMuted = false;
  bool _isSpeakerOn = true;
  late final lk.EventsListener<lk.RoomEvent> _roomListener;
  List<Participant> _participants = [];
  
  final List<ChatMessage> _messages = [];
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _roomListener = widget.liveRoom.createListener();
    _roomListener
      ..on<lk.RoomDisconnectedEvent>((_) => widget.onLeave())
      ..on<lk.ParticipantConnectedEvent>((_) => _syncParticipants())
      ..on<lk.ParticipantDisconnectedEvent>((_) => _syncParticipants())
      ..on<lk.ActiveSpeakersChangedEvent>((_) => _syncParticipants())
      ..on<lk.DataReceivedEvent>((event) {
        final decoded = utf8.decode(event.data);
        _handleIncomingChatMessage(event.participant?.identity ?? 'Unknown', decoded);
      });

    _syncParticipants();
    
    // Add a welcome message
    _messages.add(ChatMessage(
      id: 'system',
      userName: 'System',
      text: '가장 최근에 올라온 대화가 없습니다. 채팅을 시작해보세요!',
      timestamp: DateTime.now(),
      isMe: false,
    ));
  }

  @override
  void dispose() {
    _roomListener.dispose();
    _chatController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _syncParticipants() {
    final speakers = widget.liveRoom.activeSpeakers.map((p) => p.identity).toSet();
    final List<Participant> list = [];

    final local = widget.liveRoom.localParticipant;
    if (local != null) {
      list.add(Participant(
        nickname: local.identity,
        isHost: false,
        isSpeaking: speakers.contains(local.identity),
      ));
    }

    for (final remote in widget.liveRoom.remoteParticipants.values) {
      list.add(Participant(
        nickname: remote.identity,
        isHost: false,
        isSpeaking: speakers.contains(remote.identity),
      ));
    }

    if (mounted) {
      setState(() {
        _participants = list;
      });
    }
  }

  Future<void> _toggleMute() async {
    final enabled = _isMuted;
    await widget.liveRoom.localParticipant?.setMicrophoneEnabled(enabled);
    setState(() => _isMuted = !_isMuted);
  }

  Future<void> _toggleSpeaker() async {
    final next = !_isSpeakerOn;
    await widget.liveRoom.setSpeakerOn(next);
    setState(() => _isSpeakerOn = next);
  }

  Future<void> _sendChatMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty) return;

    try {
      await widget.liveRoom.localParticipant?.publishData(utf8.encode(text));
      _chatController.clear();
      
      final myIdentity = widget.liveRoom.localParticipant?.identity ?? 'Me';
      setState(() {
        _messages.add(ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          userName: myIdentity,
          text: text,
          timestamp: DateTime.now(),
          isMe: true,
        ));
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint('Error sending data: $e');
    }
  }

  void _handleIncomingChatMessage(String senderIdentity, String text) {
    setState(() {
      _messages.add(ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userName: senderIdentity,
        text: text,
        timestamp: DateTime.now(),
        isMe: false,
      ));
    });
    _scrollToBottom();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.textPrimaryLight),
                    onPressed: widget.onLeave,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(widget.room.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18)),
                        Text(
                          '${_participants.length} people online',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.textSecondaryLight),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined, color: AppTheme.textPrimaryLight),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // Participant Grid
            Container(
              height: 120,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _participants.isEmpty
                  ? Center(
                      child: Text('Loading...', style: Theme.of(context).textTheme.bodySmall),
                    )
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _participants.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 24),
                      itemBuilder: (context, index) {
                        return ParticipantTile(participant: _participants[index]);
                      },
                    ),
            ),

            // Chat Area
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.03), offset: const Offset(0, -4), blurRadius: 10),
                  ],
                ),
                child: Column(
                  children: [
                    // Handle
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(2)),
                      ),
                    ),
                    // Messages
                    Expanded(
                      child: ListView.separated(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        itemCount: _messages.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          return _buildChatMessage(msg);
                        },
                      ),
                    ),
                    // Input Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(
                        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
                        color: Colors.white,
                      ),
                      child: Row(
                        children: [
                          // Mic Toggle
                          GestureDetector(
                            onTap: _toggleMute,
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: const Color(0xFFF3F4F6),
                              child: Icon(
                                _isMuted ? Icons.mic_off : Icons.mic,
                                color: _isMuted ? AppTheme.danger : AppTheme.textPrimaryLight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Speaker Toggle
                          GestureDetector(
                            onTap: _toggleSpeaker,
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: const Color(0xFFF3F4F6),
                              child: Icon(
                                _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
                                color: _isSpeakerOn ? AppTheme.textPrimaryLight : AppTheme.danger,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Text Input
                          Expanded(
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _chatController,
                                      onSubmitted: (_) => _sendChatMessage(),
                                      decoration: InputDecoration(
                                        hintText: 'Type a message...',
                                        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppTheme.textSecondaryLight),
                                        border: InputBorder.none,
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.send, color: AppTheme.primary, size: 20),
                                    onPressed: _sendChatMessage,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Leave BTN
                          GestureDetector(
                            onTap: widget.onLeave,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Text(
                                'Leave',
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      color: AppTheme.danger,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatMessage(ChatMessage msg) {
    if (msg.id == 'system') {
      return Center(
        child: Text(
          msg.text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
        ),
      );
    }
    
    return Row(
      mainAxisAlignment: msg.isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!msg.isMe) ...[
          CircleAvatar(
            radius: 14,
            backgroundImage: NetworkImage('https://picsum.photos/seed/${msg.userName}/100'),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Column(
            crossAxisAlignment: msg.isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(
                msg.isMe ? 'Me' : msg.userName,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.textSecondaryLight, fontSize: 10),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: msg.isMe ? AppTheme.primary : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: msg.isMe ? const Radius.circular(20) : Radius.zero,
                    bottomRight: msg.isMe ? Radius.zero : const Radius.circular(20),
                  ),
                ),
                child: Text(
                  msg.text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: msg.isMe ? Colors.white : AppTheme.textPrimaryLight,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (msg.isMe) ...[
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 14,
            backgroundColor: AppTheme.primary.withOpacity(0.2),
            backgroundImage: const NetworkImage('https://picsum.photos/seed/user/100'),
          ),
        ],
      ],
    );
  }
}
