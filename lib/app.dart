import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/supabase/bucket_repository.dart';
import 'data/supabase/plan_repository.dart';
import 'data/supabase/profile_repository.dart';
import 'data/supabase/review_repository.dart';
import 'data/supabase/ticket_repository.dart';
import 'data/supabase/top4_repository.dart';
import 'data/tmdb/tmdb_repository.dart';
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
    this.tmdbRepository,
    this.bucketRepository,
    this.top4Repository,
    this.planRepository,
    this.ticketRepository,
    this.reviewRepository,
    this.profileRepository,
  });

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
  late final TmdbRepository _tmdbRepository;
  late final BucketRepository _bucketRepository;
  late final Top4Repository _top4Repository;
  late final PlanRepository _planRepository;
  late final TicketRepository _ticketRepository;
  late final ReviewRepository _reviewRepository;
  late final ProfileRepository _profileRepository;

  @override
  void initState() {
    super.initState();
    _tmdbRepository = widget.tmdbRepository ?? TmdbRepository();
    _bucketRepository = widget.bucketRepository ?? BucketRepository();
    _top4Repository = widget.top4Repository ?? Top4Repository();
    _planRepository = widget.planRepository ?? PlanRepository();
    _ticketRepository = widget.ticketRepository ?? TicketRepository();
    _reviewRepository = widget.reviewRepository ?? ReviewRepository();
    _profileRepository = widget.profileRepository ?? ProfileRepository();
    _router = buildRouter();
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<TmdbRepository>.value(value: _tmdbRepository),
        Provider<BucketRepository>.value(value: _bucketRepository),
        Provider<Top4Repository>.value(value: _top4Repository),
        Provider<PlanRepository>.value(value: _planRepository),
        Provider<TicketRepository>.value(value: _ticketRepository),
        Provider<ReviewRepository>.value(value: _reviewRepository),
        Provider<ProfileRepository>.value(value: _profileRepository),
        ChangeNotifierProvider(
          create: (_) => DiscoverProvider(tmdbRepository: _tmdbRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => SearchProvider(tmdbRepository: _tmdbRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => MovieDetailsProvider(
            tmdbRepository: _tmdbRepository,
            bucketRepository: _bucketRepository,
            reviewRepository: _reviewRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => BucketProvider(bucketRepository: _bucketRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => Top4Provider(top4Repository: _top4Repository),
        ),
        ChangeNotifierProvider(
          create: (_) => CreatePlanProvider(planRepository: _planRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TicketProvider(ticketRepository: _ticketRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ReviewProvider(reviewRepository: _reviewRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(
            profileRepository: _profileRepository,
            reviewRepository: _reviewRepository,
          ),
        ),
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
