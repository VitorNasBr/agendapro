import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user.dart';

/// Sessão salva: token JWT + usuário logado.
class Session {
  const Session({required this.token, required this.user});

  final String token;
  final AppUser user;

  bool get isProfessional => user.isProfessional;
}

/// Onde a sessão fica guardada entre aberturas do app.
abstract class AuthStorage {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear();
}

class SecureAuthStorage implements AuthStorage {
  SecureAuthStorage([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _tokenKey = 'agendapro.token';
  static const _userKey = 'agendapro.user';

  @override
  Future<Session?> read() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final user = await _storage.read(key: _userKey);
      if (token == null || user == null) return null;
      return Session(token: token, user: AppUser.fromJson(jsonDecode(user) as Map<String, dynamic>));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(Session session) async {
    await _storage.write(key: _tokenKey, value: session.token);
    await _storage.write(key: _userKey, value: jsonEncode(session.user.toJson()));
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }
}

/// Usada nos testes.
class MemoryAuthStorage implements AuthStorage {
  MemoryAuthStorage([this.session]);

  Session? session;

  @override
  Future<Session?> read() async => session;

  @override
  Future<void> write(Session session) async => this.session = session;

  @override
  Future<void> clear() async => session = null;
}
