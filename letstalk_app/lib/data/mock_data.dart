import '../models/participant.dart';
import '../models/lobby_room.dart';

List<LobbyRoom> buildMockRooms() {
  return [
    const LobbyRoom(
      id: 'rm_1',
      title: '점심 뭐 먹지?',
      capacity: 6,
      count: 3,
      hostNickname: '민수',
    ),
    const LobbyRoom(
      id: 'rm_2',
      title: '퇴근 후 수다방',
      capacity: 4,
      count: 4,
      hostNickname: '준호',
    ),
    const LobbyRoom(
      id: 'rm_3',
      title: '아침 커피 한 잔',
      capacity: 8,
      count: 1,
      hostNickname: '유나',
    ),
  ];
}
