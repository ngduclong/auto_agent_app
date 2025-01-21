import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import './screens/Home.dart';
import './screens/settings.dart';
import './screens/scaffold.dart';
import 'widgets/fade_transition_page.dart';

final appShellNavigatorKey = GlobalKey<NavigatorState>();

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      builder: (context, child) {
        if (child == null) {
          throw ('No child in .router constructor builder');
        }
        return child;
      },
      routerConfig: GoRouter(
        debugLogDiagnostics: true,
        initialLocation: '/home',
        routes: [
          ShellRoute(
            navigatorKey: appShellNavigatorKey,
            builder: (context, state, child) {
              return AppScaffold(
                selectedIndex: _getSelectedIndex(state.uri.path),
                child: child,
              );
            },
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (context, state) {
                  return FadeTransitionPage<dynamic>(
                    key: state.pageKey,
                    child: const HomeScreen(),
                  );
                },
              ),
              GoRoute(
                path: '/settings',
                pageBuilder: (context, state) {
                  return FadeTransitionPage<dynamic>(
                    key: state.pageKey,
                    child: const SettingsScreen(),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  int _getSelectedIndex(String path) {
    if (path.startsWith('/settings')) return 1;

    return 0;
  }
}
