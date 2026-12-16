import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/about_screen.dart';
import 'screens/account_screen.dart';
import 'screens/champion_picker_screen.dart';
import 'screens/comparison_screen.dart';
import 'screens/favourites_screen.dart';
import 'screens/login_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/options_screen.dart';
import 'screens/runes_screen.dart';
import 'state/providers.dart';

/// The address the app opens at. Tests override it to start anywhere.
final initialLocationProvider = Provider<String>((ref) => '/');

/// The app's router. It is rebuilt never; it re-checks the redirect each
/// time the signed-in user changes.
final routerProvider = Provider<GoRouter>((ref) {
  final authChanged = ValueNotifier<int>(0);
  ref.listen(currentUserProvider, (_, _) => authChanged.value++);
  final router = createRouter(
    initialLocation: ref.read(initialLocationProvider),
    isSignedIn: () => ref.read(currentUserProvider) != null,
    refreshListenable: authChanged,
  );
  ref.onDispose(() {
    router.dispose();
    authChanged.dispose();
  });
  return router;
});

/// Pages anyone may open without an account.
const publicPaths = {'/login', '/about'};

/// Which screen belongs to which address. Screens get only IDs from the
/// address and look the data up themselves. Everything except the login
/// and about pages needs an account.
GoRouter createRouter({
  required String initialLocation,
  required bool Function() isSignedIn,
  Listenable? refreshListenable,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final path = state.matchedLocation;
      final signedIn = isSignedIn();
      if (!signedIn && !publicPaths.contains(path)) {
        final from = state.uri.toString();
        return from == '/' ? '/login' : '/login?from=${Uri.encodeComponent(from)}';
      }
      if (signedIn && path == '/login') {
        return state.uri.queryParameters['from'] ?? '/';
      }
      return null;
    },
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/',
        builder: (context, state) => const ChampionPickerScreen(),
        routes: [
          GoRoute(
            path: 'champion/:id',
            builder: (context, state) =>
                OptionsScreen(championId: state.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'runes',
                builder: (context, state) =>
                    RunesScreen(championId: state.pathParameters['id']!),
              ),
              GoRoute(
                path: 'compare/:a/:b',
                builder: (context, state) => ComparisonScreen(
                  championId: state.pathParameters['id']!,
                  itemA: state.pathParameters['a']!,
                  itemB: state.pathParameters['b']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'favourites',
            builder: (context, state) => const FavouritesScreen(),
          ),
          GoRoute(
            path: 'account',
            builder: (context, state) => const AccountScreen(),
          ),
          GoRoute(
            path: 'about',
            builder: (context, state) => const AboutScreen(),
          ),
        ],
      ),
    ],
  );
}
