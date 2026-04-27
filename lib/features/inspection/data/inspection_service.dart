import 'package:dio/dio.dart';

class InspectionService {
  final Dio _dio;

  InspectionService(this._dio);

  Future<List<Map<String, dynamic>>> getAll() async {
    final response = await _dio.get("/inspections");
    final data = response.data["data"] as List<dynamic>;
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  Future<List<Map<String, dynamic>>> getUpdates(DateTime since) async {
    final response = await _dio.get("/inspections/updates", queryParameters: {
      "since": since.toIso8601String(),
    });
    final data = response.data["data"] as List<dynamic>;
    return data.map((e) => e as Map<String, dynamic>).toList();
  }

  Future<Map<String, dynamic>> getDetail(String id) async {
    final response = await _dio.get("/inspections/$id");
    return response.data["data"] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> sync(Map<String, dynamic> payload) async {
    final response = await _dio.post("inspections/sync", data: payload);
    return response.data["data"] as Map<String, dynamic>;
  }

  Future<void> updateStatus(String id, String status) async {
    await _dio.patch("/inspections/$id/status", data: {
      "status": status,
    });
  }
}
