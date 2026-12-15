import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/archive/presentation/archive_screen.dart';
import '../../features/favorites/presentation/saved_screen.dart';
import '../../features/quiz/presentation/quiz_screen.dart';
import '../../features/settings/presentation/about_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/shell/presentation/home_shell.dart';
import '../../features/words/presentation/today_screen.dart';
import '../../features/words/presentation/word_detail_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

/// Tabs live in a stateful shell so each keeps its scroll position; the quiz and word detail
/// open full screen above the tab bar.
GoRouter createRouter() => GoRouter(
      navigatorKey: _rootKey,
      initialLocation: '/today',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => HomeShell(shell: shell),
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: '/today', builder: (_, _) => const TodayScreen())],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: '/archive', builder: (_, _) => const ArchiveScreen())],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: '/saved', builder: (_, _) => const SavedScreen())],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/settings',
                  builder: (_, _) => const SettingsScreen(),
                  routes: [GoRoute(path: 'about', builder: (_, _) => const AboutScreen())],
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/word/:date',
          parentNavigatorKey: _rootKey,
          builder: (_, state) => WordDetailScreen(date: state.pathParameters['date']!),
        ),
        GoRoute(
          path: '/quiz/review',
          parentNavigatorKey: _rootKey,
          pageBuilder: (_, _) => const MaterialPage(fullscreenDialog: true, child: QuizScreen(wordId: null)),
        ),
        GoRoute(
          path: '/quiz/:wordId',
          parentNavigatorKey: _rootKey,
          pageBuilder: (_, state) => MaterialPage(
            fullscreenDialog: true,
            child: QuizScreen(wordId: state.pathParameters['wordId']),
          ),
        ),
      ],
    );
