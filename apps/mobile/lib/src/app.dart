import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/app_theme.dart';
import 'screens/auth_screen.dart';
import 'screens/business_dashboard_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'screens/list_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/section_badges_screen.dart';
import 'widgets/app_bottom_navigation_bar.dart';
import '../main.dart';

class CutroGoApp extends StatefulWidget {
  const CutroGoApp({super.key});

  @override
  State<CutroGoApp> createState() => _CutroGoAppState();
}

class _CutroGoAppState extends State<CutroGoApp> {
  ThemeMode _themeMode = ThemeMode.system;
  StreamSubscription<dynamic>? _authSubscription;

  @override
  void initState() {
    super.initState();
    unawaited(_loadThemePreference());
    _authSubscription = supabaseOrNull?.auth.onAuthStateChange.listen(
      (_) => unawaited(_loadThemePreference()),
    );
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  ThemeMode _parseThemeMode(String? value) => switch (value) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  String _themeModeValue(ThemeMode mode) => switch (mode) {
    ThemeMode.light => 'light',
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
  };

  Future<void> _loadThemePreference() async {
    final preferences = await SharedPreferences.getInstance();
    var mode = _parseThemeMode(
      preferences.getString('cutrogo.theme_preference'),
    );
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      try {
        final profile = await client
            .from('profiles')
            .select('theme_preference')
            .eq('id', user.id)
            .maybeSingle();
        mode = _parseThemeMode(profile?['theme_preference']?.toString());
        await preferences.setString(
          'cutrogo.theme_preference',
          _themeModeValue(mode),
        );
      } catch (error) {
        debugPrint(
          'CutroGo theme preference load failed: ${error.runtimeType}',
        );
      }
    }
    if (mounted) setState(() => _themeMode = mode);
  }

  void _previewTheme(ThemeMode mode) => setState(() => _themeMode = mode);

  Future<void> _saveTheme(ThemeMode mode) async {
    setState(() => _themeMode = mode);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'cutrogo.theme_preference',
      _themeModeValue(mode),
    );
    final client = supabaseOrNull;
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      await client
          .from('profiles')
          .update({'theme_preference': _themeModeValue(mode)})
          .eq('id', user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeController(
      themeMode: _themeMode,
      onPreviewChanged: _previewTheme,
      onSave: _saveTheme,
      child: MaterialApp.router(
        title: 'CutroGo',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('it'), Locale('en')],
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: _themeMode,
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
              builder: (context, state) => ListScreen.businesses(
                initialSearch: state.uri.queryParameters['q'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/events',
              builder: (context, state) => ListScreen.events(
                initialSearch: state.uri.queryParameters['q'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/discover',
              builder: (context, state) => ListScreen.discover(
                initialSearch: state.uri.queryParameters['q'],
              ),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/services',
              builder: (context, state) => ListScreen.services(
                initialSearch: state.uri.queryParameters['q'],
              ),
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
      builder: (context, state) => RootNavigationGuard(
        child: AuthScreen(
          startWithRegistration:
              state.uri.queryParameters['mode'] == 'register',
        ),
      ),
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
        bottomNavigationBar: AppBottomNavigationBar(
          selectedIndex: switch (navigationShell.currentIndex) {
            1 => 1,
            2 => 2,
            3 || 4 => 3,
            5 => 4,
            _ => 0,
          },
          onDestinationSelected: (index) =>
              navigationShell.goBranch(switch (index) {
                1 => 1,
                2 => 2,
                3 => 3,
                4 => 5,
                _ => 0,
              }),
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
