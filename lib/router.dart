import 'package:go_router/go_router.dart';

import 'screens/about_screen.dart';
import 'screens/champion_picker_screen.dart';
import 'screens/comparison_screen.dart';
import 'screens/favourites_screen.dart';
import 'screens/not_found_screen.dart';
import 'screens/options_screen.dart';
import 'screens/runes_screen.dart';

/// Which screen belongs to which address. Screens get only IDs from the
/// address and look the data up themselves.
GoRouter createRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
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
            path: 'about',
            builder: (context, state) => const AboutScreen(),
          ),
        ],
      ),
    ],
  );
}
