import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/documents_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/story_screen.dart';
import 'screens/study_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: DocuMindApp()));
}

Page<void> _fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    child: child,
    transitionsBuilder: (_, animation, _, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.025),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final _router = GoRouter(
  initialLocation: '/welcome',
  redirect: (context, state) {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final path = state.uri.path;
      final isAuthRoute = path == '/auth';
      final isWelcomeRoute = path == '/welcome';
      final isPreview = state.uri.queryParameters['preview'] == '1';
      if (user == null && !isAuthRoute && !isWelcomeRoute) return '/welcome';
      if (user != null && (isAuthRoute || (isWelcomeRoute && !isPreview))) {
        return '/documents';
      }
    } catch (_) {}
    return null;
  },
  routes: [
    GoRoute(
      path: '/auth',
      pageBuilder: (_, state) => _fadePage(
        state,
        AuthScreen(
          initialRegister: state.uri.queryParameters['mode'] == 'register',
        ),
      ),
    ),
    GoRoute(path: '/welcome', pageBuilder: (_, state) => _fadePage(state, const WelcomeScreen())),
    ShellRoute(
      builder: (context, state, child) {
        final c = AppColors.of(context);
        final wide = isWide(context);
        final loc = state.uri.path;
        final index = loc.startsWith('/chat')
            ? 1
            : loc.startsWith('/study')
                ? 2
                : loc.startsWith('/story')
                    ? 3
                    : loc.startsWith('/settings')
                        ? 4
                        : 0;
        void onSelect(int i) {
          if (i == 0) context.go('/documents');
          if (i == 1) context.go('/chat');
          if (i == 2) context.go('/study');
          if (i == 3) context.go('/story');
          if (i == 4) context.go('/settings');
        }

        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  backgroundColor: c.card,
                  selectedIndex: index,
                  onDestinationSelected: onSelect,
                  labelType: NavigationRailLabelType.all,
                  indicatorColor: c.primary.withValues(alpha: 0.2),
                  selectedIconTheme: IconThemeData(color: c.primary),
                  unselectedIconTheme: IconThemeData(color: c.muted),
                  selectedLabelTextStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.primary),
                  unselectedLabelTextStyle: TextStyle(fontSize: 12, color: c.muted),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: c.primaryGradient,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: c.primary.withValues(alpha: 0.28),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.auto_stories_rounded,
                        size: 22,
                        color: c.onOrange,
                      ),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder_rounded), label: Text('Documents')),
                    NavigationRailDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded), label: Text('Chat')),
                    NavigationRailDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school_rounded), label: Text('Study')),
                    NavigationRailDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: Text('Story')),
                    NavigationRailDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: Text('Settings')),
                  ],
                ),
                VerticalDivider(width: 1, thickness: 1, color: c.border),
                Expanded(child: child),
              ],
            ),
          );
        }

        return Scaffold(
          body: child,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: c.card,
              border: Border(top: BorderSide(color: c.border, width: 1)),
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              indicatorColor: c.primary.withValues(alpha: 0.2),
              selectedIndex: index,
              onDestinationSelected: onSelect,
              destinations: [
                NavigationDestination(
                  icon: Icon(Icons.folder_outlined, color: c.muted),
                  selectedIcon: Icon(Icons.folder_rounded, color: c.primary),
                  label: 'Documents',
                ),
                NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline_rounded, color: c.muted),
                  selectedIcon: Icon(Icons.chat_bubble_rounded, color: c.primary),
                  label: 'Chat',
                ),
                NavigationDestination(
                  icon: Icon(Icons.school_outlined, color: c.muted),
                  selectedIcon: Icon(Icons.school_rounded, color: c.primary),
                  label: 'Study',
                ),
                NavigationDestination(
                  icon: Icon(Icons.auto_stories_outlined, color: c.muted),
                  selectedIcon: Icon(Icons.auto_stories_rounded, color: c.primary),
                  label: 'Story',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined, color: c.muted),
                  selectedIcon: Icon(Icons.settings_rounded, color: c.primary),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        );
      },
      routes: [
        GoRoute(
          path: '/documents',
          pageBuilder: (_, state) => _fadePage(state, const DocumentsScreen()),
        ),
        GoRoute(
          path: '/story',
          pageBuilder: (_, state) => _fadePage(
            state,
            StoryScreen(initialDocId: state.uri.queryParameters['docId']),
          ),
        ),
        GoRoute(
          path: '/chat',
          pageBuilder: (_, state) => _fadePage(
            state,
            ChatScreen(
              initialQuestion: state.uri.queryParameters['q'],
              initialDocId: state.uri.queryParameters['docId'],
            ),
          ),
        ),
        GoRoute(
          path: '/study',
          pageBuilder: (_, state) => _fadePage(
            state,
            StudyScreen(initialDocId: state.uri.queryParameters['docId']),
          ),
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (_, state) => _fadePage(state, const SettingsScreen()),
        ),
      ],
    ),
  ],
);

class DocuMindApp extends ConsumerWidget {
  const DocuMindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);
    final accent = ref.watch(themeAccentProvider);
    return MaterialApp.router(
      title: 'DocuMind AI',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(accent),
      darkTheme: buildDarkTheme(accent),
      themeMode: mode,
      routerConfig: _router,
    );
  }
}
