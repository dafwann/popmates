import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../../core/config.dart';
import '../../core/result/result.dart';
import '../models/movie.dart';

class TmdbRepository {
  TmdbRepository({
    http.Client? client,
    String? token,
  })  : _client = client ?? http.Client(),
        _token = token ?? AppConfig.tmdbToken;

  final http.Client _client;
  final String _token;

  static const _baseUrl = 'https://api.themoviedb.org/3';

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_token',
        'Accept': 'application/json',
      };

  /// 1. Trending movies this week (trending/movie/week)
  Future<Result<List<Movie>>> getTrendingMovies({int page = 1}) async {
    final uri = Uri.parse('$_baseUrl/trending/movie/week?page=$page');
    return _fetchMovieList(uri);
  }

  /// 2. Search movies by keyword (search/movie)
  Future<Result<List<Movie>>> searchMovies({
    required String query,
    int page = 1,
  }) async {
    final encodedQuery = Uri.encodeComponent(query.trim());
    final uri = Uri.parse('$_baseUrl/search/movie?query=$encodedQuery&page=$page');
    return _fetchMovieList(uri);
  }

  /// 3. Discover movies by genres (Pick a Vibe)
  Future<Result<List<Movie>>> discoverByGenres({
    required String withGenres,
    int page = 1,
    String sortBy = 'popularity.desc',
  }) async {
    final uri = Uri.parse(
      '$_baseUrl/discover/movie?with_genres=$withGenres&sort_by=$sortBy&page=$page',
    );
    return _fetchMovieList(uri);
  }

  /// 4. Can't Decide: Random 1 movie from discover with page 1..20 and vote_count.gte=200
  Future<Result<Movie>> getRandomMovie({
    String? withGenres,
    Random? random,
  }) async {
    final r = random ?? Random();
    final randomPage = r.nextInt(20) + 1; // 1..20

    var url = '$_baseUrl/discover/movie?page=$randomPage&vote_count.gte=200&sort_by=popularity.desc';
    if (withGenres != null && withGenres.isNotEmpty) {
      url += '&with_genres=$withGenres';
    }

    try {
      final res = await _client.get(Uri.parse(url), headers: _headers);
      if (res.statusCode != 200) {
        return Err('Gagal mengambil film acak (${res.statusCode})');
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        return const Err('Tidak ada film yang cocok untuk diacak');
      }

      final movies = results.map((e) => Movie.fromJson(e as Map<String, dynamic>)).toList();
      final chosen = movies[r.nextInt(movies.length)];
      return Ok(chosen);
    } catch (e) {
      return Err('Kesalahan jaringan: $e', cause: e);
    }
  }

  /// 5. Movie Details with credits (movie/{id}?append_to_response=credits)
  Future<Result<MovieDetails>> getMovieDetails(int movieId) async {
    final uri = Uri.parse('$_baseUrl/movie/$movieId?append_to_response=credits');
    try {
      final res = await _client.get(uri, headers: _headers);
      if (res.statusCode != 200) {
        return Err('Gagal memuat detail film (${res.statusCode})');
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return Ok(MovieDetails.fromJson(data));
    } catch (e) {
      return Err('Kesalahan jaringan: $e', cause: e);
    }
  }

  /// Helper to fetch and parse a list of movies from a TMDB endpoint
  Future<Result<List<Movie>>> _fetchMovieList(Uri uri) async {
    try {
      final res = await _client.get(uri, headers: _headers);
      if (res.statusCode != 200) {
        return Err('Gagal mengambil data (${res.statusCode})');
      }

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];
      final movies = results
          .map((item) => Movie.fromJson(item as Map<String, dynamic>))
          .toList();
      return Ok(movies);
    } catch (e) {
      return Err('Kesalahan jaringan: $e', cause: e);
    }
  }
}
