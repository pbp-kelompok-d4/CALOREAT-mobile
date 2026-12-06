import 'package:flutter/foundation.dart';
import 'package:caloreat_mobile/models/user.dart';
import 'package:caloreat_mobile/services/api_client.dart';

/// Holds the in-memory authentication session for the current app run.
class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken}) : _token = initialToken;

  final ApiClient _apiClient;
  String? _token;
  User? _user;

  String? get token => _token;
  User? get user => _user;
  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    final token = await _apiClient.obtainToken(username, password);
    final user = await _apiClient.me(token: token);
    _token = token;
    _user = user;
    notifyListeners();
  }

  Future<void> register(Map<String, dynamic> data) async {
    await _apiClient.register(data);
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;

    try {
      await _apiClient.logout(token: current);
    } on ApiException {
      // Server rejected or already invalidated the token; clear locally anyway.
    } finally {
      _token = null;
      _user = null;
      notifyListeners();
    }
  }
}
