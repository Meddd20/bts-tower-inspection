import 'package:bts_tower_inspection/features/auth/data/auth_service.dart';
import 'package:bts_tower_inspection/features/auth/data/models/auth_user.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthRepository {
  final AuthService _authService;
  final FlutterSecureStorage _storage;

  AuthRepository(this._authService, this._storage);

  Future<AuthUser> login(String email, String password) async {
    try {
      final response = await _authService.login(email, password);

      final data = response["data"] as Map<String, dynamic>;
      final token = data["token"] as String;
      final user = AuthUser.fromMap(data["user"] as Map<String, dynamic>);

      await _storage.write(key: "auth_token", value: token);
      await _storage.write(key: "user_id", value: user.id);
      await _storage.write(key: "user_name", value: user.name);
      await _storage.write(key: "user_email", value: user.email);

      return user;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
    } catch (_) {
    } finally {
      _clearLocalData();
    }
  }

  Future<bool> isLoggedIn() async {
    final token = await _storage.read(key: "auth_token");
    return token != null && token.isNotEmpty;
  }

  Future<String?> getToken() async {
    return _storage.read(key: "auth_token");
  }

  Future<AuthUser?> getCurrentUser() async {
    final id = await _storage.read(key: "user_id");
    final name = await _storage.read(key: "user_name");
    final email = await _storage.read(key: "user_email");

    if (id == null || name == null || email == null) return null;

    return AuthUser(
      id: id,
      name: name,
      email: email,
      role: "technician",
    );
  }

  Future<void> _clearLocalData() async {
    await _storage.delete(key: "auth_token");
    await _storage.delete(key: "user_id");
    await _storage.delete(key: "user_name");
    await _storage.delete(key: "user_email");
  }

  Exception _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout || e.type == DioExceptionType.receiveTimeout) {
      return AuthException('Koneksi timeout. Periksa jaringan kamu.');
    }

    if (e.type == DioExceptionType.connectionError) {
      return AuthException('Tidak dapat terhubung ke server.');
    }

    final statusCode = e.response?.statusCode;

    if (statusCode == 401) {
      return AuthException('Email atau password salah.');
    }

    if (statusCode == 403) {
      return AuthException('Akun ini tidak memiliki akses.');
    }

    return AuthException('Terjadi kesalahan. Coba lagi.');
  }
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
