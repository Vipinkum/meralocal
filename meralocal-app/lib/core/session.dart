import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'strings.dart';

/// Holds the login token, the signed-in user and the chosen language.
class Session extends ChangeNotifier {
  Session() {
    api = ApiClient(() => token);
  }

  late final ApiClient api;

  bool ready = false;
  bool languageChosen = false;
  String language = 'hi';
  String? token;
  Map<String, dynamic>? user;

  bool get loggedIn => token != null && user != null;
  bool get isWorker => user?['role'] == 'worker';
  int? get userId => user?['id'] as int?;
  bool get rtl => kLanguages.firstWhere((l) => l.code == language, orElse: () => kLanguages.first).rtl;

  String t(String key) => tr(language, key);

  /// Picks the Hindi or English name from an API object that has name_hi / name_en.
  String localName(Map<dynamic, dynamic>? m) {
    if (m == null) return '';
    final hindi = language == 'hi' || language == 'braj' || language == 'hr';
    final value = hindi ? (m['name_hi'] ?? m['name_en']) : (m['name_en'] ?? m['name_hi']);
    return (value ?? '').toString();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    languageChosen = prefs.containsKey('lang');
    language = prefs.getString('lang') ?? 'hi';
    token = prefs.getString('token');

    if (token != null) {
      try {
        final res = await api.get('/me');
        user = Map<String, dynamic>.from(res['data'] as Map);
      } on ApiException catch (e) {
        if (e.status == 401) await _clearLogin(prefs);
      } catch (_) {
        // Offline: keep the token and try again on the next call.
      }
    }

    ready = true;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    language = code;
    languageChosen = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', code);
    notifyListeners();

    if (loggedIn) {
      try {
        await api.put('/me', {'language': code});
      } catch (_) {
        // The choice is saved on the phone; syncing it to the server is best effort.
      }
    }
  }

  Future<void> requestOtp(String phone) async {
    await api.post('/auth/otp/request', {'phone': phone});
  }

  Future<void> verifyOtp({required String phone, required String code, required String role, String? name}) async {
    final res = await api.post('/auth/otp/verify', {
      'phone': phone,
      'code': code,
      'role': role,
      if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
    });
    token = res['token'] as String;
    user = Map<String, dynamic>.from(res['user'] as Map);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token!);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    final res = await api.get('/me');
    user = Map<String, dynamic>.from(res['data'] as Map);
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout');
    } catch (_) {
      // Ignore: the token is dropped locally either way.
    }
    await _clearLogin(await SharedPreferences.getInstance());
    notifyListeners();
  }

  Future<void> _clearLogin(SharedPreferences prefs) async {
    token = null;
    user = null;
    await prefs.remove('token');
  }
}
