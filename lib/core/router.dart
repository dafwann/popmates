import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/models/movie.dart';
import '../data/models/review.dart';
import '../data/models/ticket_card.dart';
import '../providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../ui/screens/bucket/bucket_screen.dart';
import '../ui/screens/create_plan/create_plan_screen.dart';
import '../ui/screens/login/login_screen.dart';
import '../ui/screens/mates_review/mates_review_screen.dart';
import '../ui/screens/movie_details/movie_details_screen.dart';
import '../ui/screens/now_popping/now_popping_screen.dart';
import '../ui/screens/now_popping/see_all_screen.dart';
import '../ui/screens/pilih_username/pilih_username_screen.dart';
import '../ui/screens/pop_pass/pop_pass_screen.dart';
import '../ui/screens/pop_schedule/pop_schedule_screen.dart';
import '../ui/screens/profile/profile_screen.dart';
import '../ui/screens/search/search_screen.dart';
import '../ui/screens/ticket_box/ticket_box_screen.dart';
import '../ui/screens/write_review/write_review_screen.dart';
import '../ui/widgets/main_shell.dart';
import 'theme/app_colors.dart';

// ─── Route names (used for named navigation) ─────────────────────────────────

class Routes {
  Routes._();

  static const splash = '/splash';
  static const login = '/login';
  static const pilihUsername = '/pilih-username';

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

// ─── Pure redirect helper (unit-testable) ────────────────────────────────────

/// Determines navigation redirect target from [status] and [matchedLocation].
///
/// SRS v2.1 FR-04:
/// - initializing   -> `/splash` (prevents screen flicker)
/// - unauthenticated -> `/login`
/// - needsUsername  -> `/pilih-username`
/// - authenticated  -> `/popping` when leaving auth/splash screens
String? computeAuthRedirect({
  required AuthStatus status,
  required String matchedLocation,
}) {
  switch (status) {
    case AuthStatus.initializing:
      return matchedLocation == Routes.splash ? null : Routes.splash;
    case AuthStatus.unauthenticated:
      return matchedLocation == Routes.login ? null : Routes.login;
    case AuthStatus.needsUsername:
      return matchedLocation == Routes.pilihUsername
          ? null
          : Routes.pilihUsername;
    case AuthStatus.authenticated:
      if (matchedLocation == Routes.splash ||
          matchedLocation == Routes.login ||
          matchedLocation == Routes.pilihUsername) {
        return Routes.popping;
      }
      return null;
  }
}

// ─── Router ───────────────────────────────────────────────────────────────────

GoRouter buildRouter({
  AuthProvider? authProvider,
  String? initialLocation,
}) {
  return GoRouter(
    initialLocation: initialLocation ?? Routes.splash,
    refreshListenable: authProvider,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final status = authProvider?.status ?? AuthStatus.unauthenticated;
      return computeAuthRedirect(
        status: status,
        matchedLocation: state.matchedLocation,
      );
    },
    routes: [
      // ── Splash (while session/profile status is initializing) ─────────────
      GoRoute(
        path: Routes.splash,
        builder: (_, __) => const _AuthSplashScreen(),
      ),

      // ── Auth screens (no shell) ──────────────────────────────────────────
      GoRoute(
        path: Routes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.pilihUsername,
        builder: (_, __) => const PilihUsernameScreen(),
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
          if (state.extra is TicketCard) {
            final ticket = state.extra as TicketCard;
            final movie = Movie(
              id: ticket.movieId,
              title: ticket.movieTitle,
              posterPath: ticket.posterPath,
              releaseDate: ticket.releaseDate,
              voteAverage: 0.0,
            );
            return WriteReviewScreen(
              movie: movie,
              planId: ticket.planId,
              planType: ticket.planType,
              subtitle: ticket.location != null && ticket.location!.isNotEmpty
                  ? '${ticket.movieTitle} · ${ticket.location}'
                  : ticket.movieTitle,
            );
          }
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

class _AuthSplashScreen extends StatelessWidget {
  const _AuthSplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Popmates',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            SizedBox(height: 16),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
