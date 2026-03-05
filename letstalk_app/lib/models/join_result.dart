class JoinResult {
  final String roomId;
  final String token;
  final String serverUrl;

  const JoinResult({
    required this.roomId,
    required this.token,
    required this.serverUrl,
  });

  factory JoinResult.fromJson(Map<String, dynamic> json) {
    return JoinResult(
      roomId: json['room_id'] as String,
      token: json['token'] as String,
      serverUrl: json['server_url'] as String,
    );
  }
}
