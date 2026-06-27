import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/auth/screens/auth_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/camera/ml/cat_detector.dart';
import '../../features/camera/screens/camera_screen.dart';
import '../../features/camera/screens/catch_minigame_screen.dart';
import '../../features/collection/screens/collection_screen.dart';
import '../../features/collection/screens/figurine_detail_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/social/screens/friends_screen.dart';
import '../../features/battle/screens/battle_preview_screen.dart';
import '../../shared/widgets/app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/camera',
            builder: (context, state) => const CameraScreen(),
          ),
          GoRoute(
            path: '/collection',
            builder: (context, state) => const CollectionScreen(),
          ),
          GoRoute(
            path: '/collection/:id',
            builder: (context, state) => FigurineDetailScreen(
              figurineId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/friends',
            builder: (context, state) => const FriendsScreen(),
          ),
          GoRoute(
            path: '/battle',
            builder: (context, state) => const BattlePreviewScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/catch',
        builder: (context, state) {
          final args = state.extra as CatchArgs;
          return CatchMinigameScreen(
            photoPath: args.photoPath,
            detection: args.detection,
          );
        },
      ),
    ],
  );
});
