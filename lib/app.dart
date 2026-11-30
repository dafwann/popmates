import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/supabase/auth_repository.dart';
import 'data/supabase/bucket_repository.dart';
import 'data/supabase/plan_repository.dart';
import 'data/supabase/profile_repository.dart';
import 'data/supabase/review_repository.dart';
import 'data/supabase/ticket_repository.dart';
import 'data/supabase/top4_repository.dart';
import 'data/tmdb/tmdb_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/bucket_provider.dart';
import 'providers/create_plan_provider.dart';
import 'providers/discover_provider.dart';
import 'providers/movie_details_provider.dart';
import 'providers/profile_provider.dart';
import 'providers/review_provider.dart';
import 'providers/search_provider.dart';
import 'providers/ticket_provider.dart';
import 'providers/top4_provider.dart';

class PopmatesApp extends StatefulWidget {
  const PopmatesApp({
    super.key,
    this.authRepository,
    this.tmdbRepository,
    this.bucketRepository,
    this.top4Repository,
    this.planRepository,
    this.ticketRepository,
    this.reviewRepository,
    this.profileRepository,
  });

  final AuthRepository? authRepository;
  final TmdbRepository? tmdbRepository;
  final BucketRepository? bucketRepository;
  final Top4Repository? top4Repository;
  final PlanRepository? planRepository;
  final TicketRepository? ticketRepository;
  final ReviewRepository? reviewRepository;
  final ProfileRepository? profileRepository;

  @override
  State<PopmatesApp> createState() => _PopmatesAppState();
}

class _PopmatesAppState extends State<PopmatesApp> {
  late final GoRouter _router;
  late final AuthRepository _authRepository;
  late final AuthProvider _authProvider;
  late final TmdbRepository _tmdbRepository;
  late final BucketRepository _bucketRepository;
  late final Top4Repository _top4Repository;
  late final PlanRepository _planRepository;
  late final TicketRepository _ticketRepository;
  late final ReviewRepository _reviewRepository;
  late final ProfileRepository _profileRepository;

  late final DiscoverProvider _discoverProvider;
  late final SearchProvider _searchProvider;
  late final MovieDetailsProvider _movieDetailsProvider;
  late final BucketProvider _bucketProvider;
  late final Top4Provider _top4Provider;
  late final CreatePlanProvider _createPlanProvider;
  late final TicketProvider _ticketProvider;
  late final ReviewProvider _reviewProvider;
  late final ProfileProvider _profileProvider;

  AuthStatus? _lastAuthStatus;

  @override
  void initState() {
    super.initState();
    _authRepository = widget.authRepository ?? AuthRepository();
    _authProvider = AuthProvider(authRepository: _authRepository);
    _tmdbRepository = widget.tmdbRepository ?? TmdbRepository();
    _bucketRepository = widget.bucketRepository ?? BucketRepository();
    _top4Repository = widget.top4Repository ?? Top4Repository();
    _planRepository = widget.planRepository ?? PlanRepository();
    _ticketRepository = widget.ticketRepository ?? TicketRepository();
    _reviewRepository = widget.reviewRepository ?? ReviewRepository();
    _profileRepository = widget.profileRepository ?? ProfileRepository();

    _discoverProvider = DiscoverProvider(tmdbRepository: _tmdbRepository);
    _searchProvider = SearchProvider(tmdbRepository: _tmdbRepository);
    _movieDetailsProvider = MovieDetailsProvider(
      tmdbRepository: _tmdbRepository,
      bucketRepository: _bucketRepository,
      reviewRepository: _reviewRepository,
    );
    _bucketProvider = BucketProvider(
      bucketRepository: _bucketRepository,
      tmdbRepository: _tmdbRepository,
    );
    _top4Provider = Top4Provider(top4Repository: _top4Repository);
    _createPlanProvider = CreatePlanProvider(planRepository: _planRepository);
    _ticketProvider = TicketProvider(ticketRepository: _ticketRepository);
    _reviewProvider = ReviewProvider(reviewRepository: _reviewRepository);
    _profileProvider = ProfileProvider(
      profileRepository: _profileRepository,
      reviewRepository: _reviewRepository,
    );

    _lastAuthStatus = _authProvider.status;
    _authProvider.addListener(_onAuthChanged);

    _router = buildRouter(authProvider: _authProvider);
  }

  void _onAuthChanged() {
    final current = _authProvider.status;
    if (current == AuthStatus.authenticated) {
      _createPlanProvider.setCurrentUser(
        id: _authProvider.currentUserId,
        username: _authProvider.currentUsername,
      );
    } else if (_lastAuthStatus == AuthStatus.authenticated &&
        current == AuthStatus.unauthenticated) {
      // Reset all user-specific providers so data never leaks across accounts.
      _movieDetailsProvider.reset();
      _bucketProvider.reset();
      _top4Provider.reset();
      _createPlanProvider.reset();
      _ticketProvider.reset();
      _reviewProvider.reset();
      _profileProvider.reset();
    }
    _lastAuthStatus = current;
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onAuthChanged);
    _authProvider.dispose();
    _discoverProvider.dispose();
    _searchProvider.dispose();
    _movieDetailsProvider.dispose();
    _bucketProvider.dispose();
    _top4Provider.dispose();
    _createPlanProvider.dispose();
    _ticketProvider.dispose();
    _reviewProvider.dispose();
    _profileProvider.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: _authRepository),
        Provider<TmdbRepository>.value(value: _tmdbRepository),
        Provider<BucketRepository>.value(value: _bucketRepository),
        Provider<Top4Repository>.value(value: _top4Repository),
        Provider<PlanRepository>.value(value: _planRepository),
        Provider<TicketRepository>.value(value: _ticketRepository),
        Provider<ReviewRepository>.value(value: _reviewRepository),
        Provider<ProfileRepository>.value(value: _profileRepository),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<DiscoverProvider>.value(value: _discoverProvider),
        ChangeNotifierProvider<SearchProvider>.value(value: _searchProvider),
        ChangeNotifierProvider<MovieDetailsProvider>.value(
          value: _movieDetailsProvider,
        ),
        ChangeNotifierProvider<BucketProvider>.value(value: _bucketProvider),
        ChangeNotifierProvider<Top4Provider>.value(value: _top4Provider),
        ChangeNotifierProvider<CreatePlanProvider>.value(
          value: _createPlanProvider,
        ),
        ChangeNotifierProvider<TicketProvider>.value(value: _ticketProvider),
        ChangeNotifierProvider<ReviewProvider>.value(value: _reviewProvider),
        ChangeNotifierProvider<ProfileProvider>.value(value: _profileProvider),
      ],
      child: MaterialApp.router(
        title: 'Popmates',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        routerConfig: _router,
      ),
    );
  }
}
