import 'package:dio/dio.dart';

class SyncService {
  final Dio _dio;

  SyncService(this._dio);

  Future<DateTime?> lastSyncAt() async {
    final response = await _dio.get("/sync/last");
    final data = response.data["data"] as Map<String, dynamic>;
    final timestamp = data["last_updated_at"] as String?;

    if (timestamp == null) return null;
    return DateTime.parse(timestamp);
  }
}
