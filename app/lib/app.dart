import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n.dart';
import 'core/providers.dart';
import 'core/reminders.dart';
import 'core/theme.dart';
import 'features/auth/auth_screens.dart';
import 'features/driver/checkout_screen.dart';
import 'features/driver/space_screen.dart';
import 'features/home.dart';
import 'features/owner/add_space_screen.dart';
import 'features/owner/manage_space_screen.dart';
import 'features/profile/help_screen.dart';
import 'features/profile/preview_screen.dart';
import 'features/profile/vehicle_screen.dart';
import 'features/profile/verify_screen.dart';
import 'features/trip/booking_screen.dart';
import 'features/trip/report_screen.dart';
import 'widgets/common.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref
    ..onDispose(refresh.dispose)
    ..listen(userProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (_, state) {
      final user = ref.read(userProvider);
      final path = state.uri.path;
      final signingIn = path == '/welcome' || path == '/login';
      if (user == null) return signingIn ? null : '/welcome';
      if (user.name.isEmpty) return path == '/setup' ? null : '/setup';
      return signingIn || path == '/setup' || path == '/' ? '/home' : null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/home'),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/setup', builder: (_, _) => const SetupScreen()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'space/:id',
            builder: (_, s) => SpaceScreen(s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'checkout',
                builder: (_, s) => CheckoutScreen(s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'booking/:id',
            builder: (_, s) => BookingScreen(s.pathParameters['id']!),
            routes: [
              GoRoute(
                path: 'report',
                builder: (_, s) => ReportScreen(s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(path: 'add-space', builder: (_, _) => const AddSpaceScreen()),
          GoRoute(
            path: 'manage/:id',
            builder: (_, s) => ManageSpaceScreen(s.pathParameters['id']!),
          ),
          GoRoute(path: 'vehicle', builder: (_, _) => const VehicleScreen()),
          GoRoute(path: 'verify', builder: (_, _) => const VerifyScreen()),
          GoRoute(path: 'help', builder: (_, _) => const HelpScreen()),
          GoRoute(path: 'preview', builder: (_, _) => const PreviewScreen()),
        ],
      ),
    ],
    errorBuilder: (context, _) => KsPage(
      title: 'KhaaliSpot',
      children: [
        EmptyView(
          title: context.tr('Page not found', 'पेज नहीं मिला'),
          body: context.tr(
            'This link does not lead anywhere.',
            'यह लिंक कहीं नहीं जाता।',
          ),
          action: context.tr('Go to home', 'होम पर जाएँ'),
          onAction: () => context.go('/home'),
        ),
      ],
    ),
  );
  ref.onDispose(router.dispose);
  return router;
});

class KhaaliSpotApp extends ConsumerWidget {
  const KhaaliSpotApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(reminderSyncProvider);
    return MaterialApp.router(
      title: 'KhaaliSpot',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      locale: ref.watch(localeProvider),
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
