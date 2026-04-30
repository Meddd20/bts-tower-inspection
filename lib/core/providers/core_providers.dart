import 'package:bts_tower_inspection/core/database/app_database.dart';
import 'package:bts_tower_inspection/core/network/api_client.dart';
import 'package:bts_tower_inspection/core/network/interceptors/auth_interceptor.dart';
import 'package:bts_tower_inspection/core/notifications/notification_service.dart';
import 'package:bts_tower_inspection/core/sync/sync_engine.dart';
import 'package:bts_tower_inspection/features/inspection/data/inspection_service.dart';
import 'package:bts_tower_inspection/features/inspection/data/pdf_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final dio = Dio(BaseOptions(
      baseUrl: 'http://172.20.10.2:8000/api',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      }));

  dio.interceptors.add(AuthInterceptor(storage));

  return dio;
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  return SyncEngine(ref.watch(databaseProvider), ref.watch(inspectionServiceProvider));
});

final inspectionServiceProvider = Provider<InspectionService>((ref) {
  return InspectionService(ref.watch(dioProvider));
});

final connectivityProvider = StreamProvider<ConnectivityResult>((ref) {
  return Connectivity().onConnectivityChanged.map((result) => result.first);
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});

final pdfServiceProvoider = Provider<PdfService>((ref) {
  return PdfService();
});
