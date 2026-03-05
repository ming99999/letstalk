class Participant {
  final String nickname;
  final bool isHost;
  final bool isSpeaking;

  const Participant({
    required this.nickname,
    this.isHost = false,
    this.isSpeaking = false,
  });

  Participant copyWith({
    String? nickname,
    bool? isHost,
    bool? isSpeaking,
  }) {
    return Participant(
      nickname: nickname ?? this.nickname,
      isHost: isHost ?? this.isHost,
      isSpeaking: isSpeaking ?? this.isSpeaking,
    );
  }
}
