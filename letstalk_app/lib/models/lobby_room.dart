class LobbyRoom {
  final String id;
  final String title;
  final int capacity;
  final int count;
  final String hostNickname;

  const LobbyRoom({
    required this.id,
    required this.title,
    required this.capacity,
    required this.count,
    required this.hostNickname,
  });

  bool get isFull => count >= capacity;

  factory LobbyRoom.fromJson(Map<String, dynamic> json) {
    return LobbyRoom(
      id: json['room_id'] as String,
      title: json['title'] as String,
      capacity: (json['capacity'] as num).toInt(),
      count: (json['count'] as num).toInt(),
      hostNickname: json['host_nickname'] as String,
    );
  }
}
