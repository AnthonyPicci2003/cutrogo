import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';

import 'theme/app_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/business_dashboard_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/list_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/section_badges_screen.dart';
import 'widgets/badge_uploader.dart';
import 'widgets/section_badge_icon.dart';

class CutroGoApp extends StatefulWidget {
  const CutroGoApp({super.key});

  @override
  State<CutroGoApp> createState() => _CutroGoAppState();
}

class _CutroGoAppState extends State<CutroGoApp> {
  bool _isDark = false;

  void _setDark(bool value) => setState(() => _isDark = value);

  @override
  Widget build(BuildContext context) {
    return AppThemeController(
      isDark: _isDark,
      onChanged: _setDark,
      child: MaterialApp.router(
        title: 'CutroGo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
        routerConfig: _router,
        builder: (context, child) => child ?? const SizedBox.shrink(),
      ),
    );
  }
}

class RootNavigationGuard extends StatefulWidget {
  const RootNavigationGuard({required this.child, super.key});

  final Widget child;

  @override
  State<RootNavigationGuard> createState() => _RootNavigationGuardState();
}

class _RootNavigationGuardState extends State<RootNavigationGuard> {
  bool _handlingBack = false;

  Future<void> _handleBack() async {
    if (_handlingBack) return;
    _handlingBack = true;
    try {
      final path = _router.routeInformationProvider.value.uri.path;
      if (path != '/home') {
        if (context.canPop()) {
          context.pop();
        } else {
          _router.go('/home');
        }
        return;
      }

      final shouldExit = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Vuoi uscire da CutroGo?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annulla'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Esci'),
            ),
          ],
        ),
      );
      if (shouldExit == true) await SystemNavigator.pop();
    } finally {
      _handlingBack = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = context.canPop();
    return PopScope<Object?>(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_handleBack());
      },
      child: widget.child,
    );
  }
}

final _router = GoRouter(
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainNavigationShell(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/businesses',
              builder: (context, state) => const ListScreen.businesses(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/events',
              builder: (context, state) => const ListScreen.events(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/discover',
              builder: (context, state) => const ListScreen.discover(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/services',
              builder: (context, state) => const ListScreen.services(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/auth',
      builder: (context, state) =>
          const RootNavigationGuard(child: AuthScreen()),
    ),
    GoRoute(
      path: '/business-dashboard',
      builder: (context, state) =>
          const RootNavigationGuard(child: BusinessDashboardScreen()),
    ),
    GoRoute(
      path: '/favorites',
      builder: (context, state) =>
          const RootNavigationGuard(child: FavoritesScreen()),
    ),
    GoRoute(
      path: '/section-badges',
      builder: (context, state) =>
          const RootNavigationGuard(child: SectionBadgesScreen()),
    ),
    GoRoute(
      path: '/detail/:kind/:id',
      builder: (context, state) => RootNavigationGuard(
        child: DetailScreen(
          kind: state.pathParameters['kind']!,
          id: state.pathParameters['id']!,
        ),
      ),
    ),
  ],
);

class MainNavigationShell extends StatelessWidget {
  const MainNavigationShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (navigationShell.currentIndex != 0) {
          navigationShell.goBranch(0);
          return;
        }
        unawaited(_confirmExit(context));
      },
      child: Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: navigationShell.goBranch,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: const SectionBadgeIcon(
                category: BadgeCategory.activities,
                fallbackIcon: Icons.storefront_outlined,
              ),
              selectedIcon: const SectionBadgeIcon(
                category: BadgeCategory.activities,
                fallbackIcon: Icons.storefront_rounded,
              ),
              label: 'Attività',
            ),
            const NavigationDestination(
              icon: Icon(Icons.event_outlined),
              selectedIcon: Icon(Icons.event_rounded),
              label: 'Eventi',
            ),
            NavigationDestination(
              icon: const SectionBadgeIcon(
                category: BadgeCategory.discover,
                fallbackIcon: Icons.explore_outlined,
              ),
              selectedIcon: const SectionBadgeIcon(
                category: BadgeCategory.discover,
                fallbackIcon: Icons.explore_rounded,
              ),
              label: 'Scopri',
            ),
            NavigationDestination(
              icon: const SectionBadgeIcon(
                category: BadgeCategory.services,
                fallbackIcon: Icons.support_agent_outlined,
              ),
              selectedIcon: const SectionBadgeIcon(
                category: BadgeCategory.services,
                fallbackIcon: Icons.support_agent_rounded,
              ),
              label: 'Servizi',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profilo',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vuoi uscire da CutroGo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Esci'),
          ),
        ],
      ),
    );
    if (shouldExit == true) await SystemNavigator.pop();
  }
}
