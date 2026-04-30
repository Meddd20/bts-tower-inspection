import 'package:bts_tower_inspection/features/auth/presentation/providers/auth_provider.dart';
import 'package:bts_tower_inspection/features/auth/presentation/screens/splash_screen.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/screens/checklist_item_screen.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/screens/inspection_detail.screen.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/screens/inspection_list_screen.dart';
import 'package:bts_tower_inspection/features/inspection/presentation/screens/map_screen.dart';
import 'package:bts_tower_inspection/features/sync/presentation/screens/sync_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/login_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<AuthState?>(null);

  ref.listen(authProvider, (_, next) {
    authNotifier.value = next;
  });

  return GoRouter(
    initialLocation: "/",
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);

      if (authState.isInitializing) return null;

      final isLoggedIn = authState.isLoggedIn;
      final isOnLoginPage = state.matchedLocation == "/login";
      final isOnSplash = state.matchedLocation == "/splash";

      if (!isLoggedIn && !isOnLoginPage) return "/login";

      if (isLoggedIn && (isOnLoginPage || isOnSplash)) return "/home";

      return null;
    },
    routes: [
      GoRoute(
        path: "/",
        redirect: (_, __) => "/splash",
      ),
      GoRoute(
        path: "/splash",
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: "/login",
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: "/home",
        builder: (_, __) => const InspectionListScreen(),
      ),
      GoRoute(
        path: "/map",
        builder: (_, __) => const MapScreen(),
      ),
      GoRoute(
        path: "/sync",
        builder: (_, __) => const SyncDashboardScreen(),
      ),
      GoRoute(
        path: "/inspection/:id",
        builder: (_, state) {
          final id = state.pathParameters["id"]!;
          return InspectionDetailScreen(inspectionId: id);
        },
        routes: [
          GoRoute(
            path: "/item/:itemId",
            builder: (_, state) {
              final itemId = state.pathParameters["itemId"]!;
              final inspectionId = state.pathParameters["id"]!;
              final extra = state.extra as Map<String, dynamic>?;

              return ChecklistItemScreen(
                itemId: itemId,
                inspectionId: inspectionId,
                itemIndex: extra?["itemIndex"] as int? ?? 0,
                totalItems: extra?["totalItems"] as int? ?? 1,
              );
            },
          )
        ],
      ),
    ],
  );
});
