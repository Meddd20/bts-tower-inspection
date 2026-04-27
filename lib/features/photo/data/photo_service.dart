import 'package:dio/dio.dart';

class PhotoService {
  final Dio _dio;

  PhotoService(this._dio);

  Future<Map<String, dynamic>> upload(String itemId, String localPath) async {
    final formData = FormData.fromMap({
      "item_id": itemId,
      "photo": await MultipartFile.fromFile(localPath, filename: localPath.split("/").last),
    });

    final response = await _dio.post(
      "/photos/upload",
      data: formData,
    );

    return response.data["data"] as Map<String, dynamic>;
  }

  Future<void> delete(String id) async {
    await _dio.delete("/photos/$id");
  }
}
