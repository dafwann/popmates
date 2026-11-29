import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/tmdb/tmdb_repository.dart';
import 'providers/discover_provider.dart';
import 'providers/movie_details_provider.dart';
import 'providers/search_provider.dart';

class PopmatesApp extends StatefulWidget {
  const PopmatesApp({
    super.key,
    this.tmdbRepository,
  });

  final TmdbRepository? tmdbRepository;

  @override
  State<PopmatesApp> createState() => _PopmatesAppState();
}

class _PopmatesAppState extends State<PopmatesApp> {
  late final GoRouter _router;
  late final TmdbRepository _tmdbRepository;

  @override
  void initState() {
    super.initState();
    _tmdbRepository = widget.tmdbRepository ?? TmdbRepository();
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
        ChangeNotifierProvider(
          create: (_) => DiscoverProvider(tmdbRepository: _tmdbRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => SearchProvider(tmdbRepository: _tmdbRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => MovieDetailsProvider(tmdbRepository: _tmdbRepository),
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
