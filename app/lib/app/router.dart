import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/favorites/favorites_screen.dart';
import '../features/library/books_screen.dart';
import '../features/library/library_screen.dart';
import '../features/search/search_screen.dart';
import '../features/setlists/setlist_screen.dart';
import '../features/setlists/setlists_screen.dart';
import '../features/settings/note_packs_screen.dart';
import '../features/settings/recent_songs_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/shell/home_shell.dart';
import '../features/song/song_screen.dart';
import '../features/submissions/submission_form_screen.dart';
import '../features/submissions/submissions_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/library',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (context, state) => const BooksScreen(),
                routes: [
                  GoRoute(
                    path: ':book',
                    builder: (context, state) => LibraryScreen(
                      bookId:
                          int.tryParse(state.pathParameters['book'] ?? '') ?? 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                builder: (context, state) =>
                    SearchScreen(initialQuery: state.uri.queryParameters['q'] ?? ''),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const FavoritesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/setlists',
                builder: (context, state) => const SetlistsScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) => SetlistScreen(
                      collectionId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/song/:number',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SongScreen(
          songNumber: int.tryParse(state.pathParameters['number'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/submissions',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SubmissionsScreen(),
      ),
      GoRoute(
        path: '/submissions/new',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SubmissionFormScreen(),
      ),
      GoRoute(
        path: '/recent',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const RecentSongsScreen(),
      ),
      GoRoute(
        path: '/notes',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotePacksScreen(),
      ),
    ],
  );
}
