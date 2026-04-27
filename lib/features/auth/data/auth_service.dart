import 'package:dio/dio.dart';

class AuthService {
  final Dio _dio;

  AuthService(this._dio);

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post("/login", data: {
      "email": email,
      "password": password,
    });

    return response.data as Map<String, dynamic>;
  }

  Future<void> logout() async {
    await _dio.post("/logout");
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get("/me");
    return response.data as Map<String, dynamic>;
  }
}
