import 'package:shared_preferences/shared_preferences.dart';

class LoginHelper {
  static Future<Map<String, dynamic>> getUser() async {
    final prefs = await SharedPreferences.getInstance();

    String? storedName = prefs.getString('name');
    int? role = prefs.getInt('role') ?? prefs.getInt('loginType');
    int? id = prefs.getInt('userId');

    return {
      'name': storedName,
      'role': role,
      'id': id,
    };
  }
}
