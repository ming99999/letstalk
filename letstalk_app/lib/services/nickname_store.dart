import 'package:shared_preferences/shared_preferences.dart';

class NicknameStore {
  static const _key = 'nickname';

  Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  Future<void> save(String nickname) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, nickname);
  }
}
