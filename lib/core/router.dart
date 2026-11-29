import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import '../data/models/movie.dart';
import '../data/models/review.dart';
import '../providers/ticket_provider.dart';
import '../ui/screens/bucket/bucket_screen.dart';
import '../ui/screens/create_plan/create_plan_screen.dart';
import '../ui/screens/mates_review/mates_review_screen.dart';
import '../ui/screens/movie_details/movie_details_screen.dart';
import '../ui/screens/now_popping/now_popping_screen.dart';
import '../ui/screens/now_popping/see_all_screen.dart';
import '../ui/screens/placeholder_screen.dart';
import '../ui/screens/pop_pass/pop_pass_screen.dart';
import '../ui/screens/pop_schedule/pop_schedule_screen.dart';
import '../ui/screens/profile/profile_screen.dart';
import '../ui/screens/search/search_screen.dart';
import '../ui/screens/ticket_box/ticket_box_screen.dart';
import '../ui/screens/write_review/write_review_screen.dart';
import '../ui/widgets/main_shell.dart';

// ─── Route names (used for named navigation) ─────────────────────────────────

class Routes {
  Routes._();

  static const login = '/login';
  static const register = '/register';
  static const resetPassword = '/reset-password';

  static const popping = '/popping';
  static const seeAll = '/popping/see-all';
  static const search = '/search';
  static const movieDetails = '/movie/:id';
  static String movieDetailsPath(int id) => '/movie/$id';

  static const bucket = '/bucket';

  static const schedule = '/schedule';
  static const createPlan = '/schedule/create-plan';

  static const tickets = '/tickets';
  static const popPass = '/tickets/:planId';
  static String popPassPath(String planId) => '/tickets/$planId';

  static const profile = '/profile';

  static const writeReview = '/review/write';
  static const matesReview = '/review/mates';
}

// ─── Router ───────────────────────────────────────────────────────────────────

GoRouter buildRouter() {
  return GoRouter(
    initialLocation: AppConfig.isAuthBypassed ? Routes.popping : Routes.login,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      if (AppConfig.isAuthBypassed) return null;

      bool loggedIn = false;
      try {
        final session = Supabase.instance.client.auth.currentSession;
        loggedIn = session != null;
      } catch (_) {
        loggedIn = false;
      }

      final loggingIn = state.matchedLocation == Routes.login ||
          state.matchedLocation == Routes.register ||
          state.matchedLocation == Routes.resetPassword;

      if (!loggedIn && !loggingIn) return Routes.login;
      if (loggedIn && loggingIn) return Routes.popping;
      return null;
    },
    routes: [
      // ── Auth screens (no shell) ──────────────────────────────────────────
      GoRoute(
        path: Routes.login,
        builder: (_, __) => const PlaceholderScreen(title: '01 Login'),
      ),
      GoRoute(
        path: Routes.register,
        builder: (_, __) => const PlaceholderScreen(title: '02 Register'),
      ),
      GoRoute(
        path: Routes.resetPassword,
        builder: (_, __) =>
            const PlaceholderScreen(title: 'Reset Password'),
      ),

      // ── Main shell with 5-tab bottom nav ────────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) {
          final pendingCount = context.watch<TicketProvider?>()?.pendingCount ?? 0;
          return MainShell(navigationShell: shell, pendingCount: pendingCount);
        },
        branches: [
          // Tab 0 – Popping
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.popping,
                builder: (_, __) => const NowPoppingScreen(),
                routes: [
                  GoRoute(
                    path: 'see-all',
                    builder: (_, __) => const SeeAllScreen(),
                  ),
                ],
              ),
              GoRoute(
                path: Routes.search,
                builder: (_, __) => const SearchScreen(),
              ),
              GoRoute(
                path: Routes.movieDetails,
                builder: (context, state) {
                  final idStr = state.pathParameters['id'] ?? '0';
                  final movieId = int.tryParse(idStr) ?? 0;
                  return MovieDetailsScreen(movieId: movieId);
                },
              ),
            ],
          ),

          // Tab 1 – Bucket (Bucket / Top 4 / Journal sub-tabs handled inside screen)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.bucket,
                builder: (_, __) => const BucketScreen(),
              ),
            ],
          ),

          // Tab 2 – Schedule
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.schedule,
                builder: (context, state) => PopScheduleScreen(
                  showSuccessSnackbar:
                      state.extra is String ? state.extra as String : null,
                ),
                routes: [
                  GoRoute(
                    path: 'create-plan',
                    builder: (context, state) => CreatePlanScreen(
                      initialMovie: state.extra is Movie ? state.extra as Movie : null,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Tab 3 – Tickets
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.tickets,
                builder: (_, __) => const TicketBoxScreen(),
                routes: [
                  GoRoute(
                    path: ':planId',
                    builder: (context, state) => PopPassScreen(
                      planId: state.pathParameters['planId'] ?? '',
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Tab 4 – Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, __) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Review screens (above shell) ─────────────────────────────────────
      GoRoute(
        path: Routes.writeReview,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          return WriteReviewScreen(
            movie: extra?['movie'] as Movie?,
            planId: extra?['planId'] as String?,
            planType: extra?['planType'] as String?,
            subtitle: extra?['subtitle'] as String?,
          );
        },
      ),
      GoRoute(
        path: Routes.matesReview,
        builder: (context, state) {
          final extra = state.extra is Map<String, dynamic>
              ? state.extra as Map<String, dynamic>
              : null;
          return MatesReviewScreen(
            movie: extra?['movie'] as Movie?,
            planId: extra?['planId'] as String?,
            isGroup: (extra?['isGroup'] as bool?) ?? true,
            subtitle: extra?['subtitle'] as String?,
            myReview: extra?['myReview'] as Review?,
          );
        },
      ),
    ],
  );
}
