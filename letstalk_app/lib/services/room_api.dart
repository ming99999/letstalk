import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/join_result.dart';
import '../models/lobby_room.dart';
import 'api_config.dart';

class RoomApi {
  final http.Client _client;

  RoomApi({http.Client? client}) : _client = client ?? http.Client();

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<List<LobbyRoom>> listRooms() async {
    final res = await _client.get(_uri('/rooms'));
    final body = _decode(res);
    if (!body['ok']) {
      throw Exception(body['error']?['message'] ?? 'room list failed');
    }
    final data = body['data'] as List<dynamic>;
    return data.map((e) => LobbyRoom.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<LobbyRoom> createRoom({
    required String title,
    required int capacity,
    required String hostNickname,
  }) async {
    final res = await _client.post(
      _uri('/rooms'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': title,
        'capacity': capacity,
        'host_nickname': hostNickname,
      }),
    );
    final body = _decode(res);
    if (!body['ok']) {
      throw Exception(body['error']?['message'] ?? 'room create failed');
    }
    return LobbyRoom.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<JoinResult> joinRoom({
    required String roomId,
    required String nickname,
  }) async {
    final res = await _client.post(
      _uri('/rooms/$roomId/join'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'nickname': nickname}),
    );
    final body = _decode(res);
    if (!body['ok']) {
      throw Exception(body['error']?['message'] ?? 'join failed');
    }
    return JoinResult.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<void> leaveRoom({
    required String roomId,
    required String nickname,
  }) async {
    final res = await _client.post(
      _uri('/rooms/$roomId/leave'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'nickname': nickname}),
    );
    final body = _decode(res);
    if (!body['ok']) {
      throw Exception(body['error']?['message'] ?? 'leave failed');
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('http ${res.statusCode}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
