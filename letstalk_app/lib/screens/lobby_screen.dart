import 'dart:async';
import 'package:flutter/material.dart';
import '../models/lobby_room.dart';
import '../theme/app_theme.dart';
import '../widgets/create_room_sheet.dart';
import '../widgets/room_card.dart';
import '../services/room_api.dart';

class LobbyScreen extends StatefulWidget {
  final String nickname;
  final Future<void> Function(LobbyRoom) onJoinRoom;

  const LobbyScreen({super.key, required this.nickname, required this.onJoinRoom});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final RoomApi _roomApi = RoomApi();
  List<LobbyRoom> _rooms = [];
  bool _loading = true;
  String? _joiningRoomId;
  String? _error;
  Timer? _refreshTimer;
  String _activeFilter = 'All';
  final List<String> _filters = ['All', 'Music', 'Gaming', 'Coffee Chat', 'Education'];

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      _loadRooms(silent: true);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadRooms({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final rooms = await _roomApi.listRooms();
      setState(() {
        _rooms = rooms;
        _error = null;
      });
    } catch (e) {
      if (!silent) setState(() => _error = 'Failed to load rooms.');
    } finally {
      if (!silent) setState(() => _loading = false);
    }
  }

  void _createRoom() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.backgroundLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) {
        return CreateRoomSheet(
          hostNickname: widget.nickname,
          onCreated: (room) async {
            try {
              final created = await _roomApi.createRoom(
                title: room.title,
                capacity: room.capacity,
                hostNickname: widget.nickname,
              );
              await widget.onJoinRoom(created);
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to create room: $e')),
              );
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundImage: const NetworkImage('https://picsum.photos/seed/user/100'),
                    backgroundColor: Colors.grey[200],
                  ),
                  const SizedBox(width: 12),
                  Text('Lobby', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search, color: AppTheme.textPrimaryLight),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: const Icon(Icons.notifications_none, color: AppTheme.textPrimaryLight),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            
            // Filters
            SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isActive = filter == _activeFilter;
                  return GestureDetector(
                    onTap: () => setState(() => _activeFilter = filter),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: isActive ? AppTheme.primary : AppTheme.cardLight,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isActive ? AppTheme.primary : const Color(0xFFE5E7EB),
                        ),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isActive ? Colors.white : AppTheme.textSecondaryLight,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Room List
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _rooms.isEmpty
                      ? Center(
                          child: Text(
                            'No rooms available.\nCreate one to start!',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppTheme.textSecondaryLight),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _loadRooms(silent: false),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                            itemCount: _rooms.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 20),
                            itemBuilder: (context, index) {
                              final room = _rooms[index];
                              return RoomCard(
                                room: room,
                                isJoining: _joiningRoomId == room.id,
                                onJoin: () async {
                                  setState(() => _joiningRoomId = room.id);
                                  try {
                                    await widget.onJoinRoom(room);
                                  } catch (e) {
                                    if (!mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Failed to join: $e')),
                                    );
                                  } finally {
                                    if (mounted) setState(() => _joiningRoomId = null);
                                  }
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: Padding(
         padding: const EdgeInsets.only(bottom: 24),
         child: FloatingActionButton.extended(
          onPressed: _createRoom,
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          elevation: 8,
          icon: const Icon(Icons.add),
          label: const Text('Create Room', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.9),
          border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildNavItem(Icons.home_filled, 'Home', true),
                _buildNavItem(Icons.explore_outlined, 'Explore', false),
                _buildNavItem(Icons.people_outline, 'Friends', false),
                _buildNavItem(Icons.person_outline, 'Profile', false),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, bool isActive) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: isActive ? AppTheme.primary : AppTheme.textSecondaryLight),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? AppTheme.primary : AppTheme.textSecondaryLight,
          ),
        ),
      ],
    );
  }
}
