import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent connection settings for the optional server.
class ServerSession {
  const ServerSession({
    required this.baseUrl,
    required this.deviceId,
    this.token,
    this.userId,
  });

  final String baseUrl;
  final String deviceId;
  final String? token;
  final String? userId;

  bool get isAuthorized => token != null;
}

class ServerSessionController extends StateNotifier<ServerSession> {
  ServerSessionController() : super(const ServerSession(baseUrl: '', deviceId: '')) {
    _load();
  }

  static const _urlKey = 'server_url';
  static const _deviceKey = 'device_id';
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    var deviceId = prefs.getString(_deviceKey);
    if (deviceId == null) {
      deviceId = _generateDeviceId();
      await prefs.setString(_deviceKey, deviceId);
    }
    state = ServerSession(
      baseUrl: prefs.getString(_urlKey) ?? 'http://10.0.2.2:8787',
      deviceId: deviceId,
      token: prefs.getString(_tokenKey),
      userId: prefs.getString(_userKey),
    );
  }

  String _generateDeviceId() {
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Future<void> update({String? baseUrl, String? token, String? userId}) async {
    final next = ServerSession(
      baseUrl: baseUrl ?? state.baseUrl,
      deviceId: state.deviceId,
      token: token ?? state.token,
      userId: userId ?? state.userId,
    );
    state = next;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, next.baseUrl);
    if (token != null) await prefs.setString(_tokenKey, token);
    if (userId != null) await prefs.setString(_userKey, userId);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    state = ServerSession(
      baseUrl: state.baseUrl,
      deviceId: state.deviceId,
    );
  }
}

final serverSessionProvider =
    StateNotifierProvider<ServerSessionController, ServerSession>(
  (ref) => ServerSessionController(),
);
