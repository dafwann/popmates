import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/movie.dart';

/// Repository for caching movies into Supabase `movies` table.
class MovieStoreRepository {
  MovieStoreRepository({SupabaseClient? client})
      : _client = client;

  final SupabaseClient? _client;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Upserts a movie into the `movies` table.
  /// If the movie already exists, conflicts on ID are ignored (`ignoreDuplicates: true`).
  Future<void> upsertMovie(Movie movie) async {
    try {
      await client.from('movies').upsert(
        {
          'id': movie.id,
          'title': movie.title,
          'poster_path': movie.posterPath,
          'release_date': movie.releaseDate,
        },
        onConflict: 'id',
        ignoreDuplicates: true,
      );
    } catch (_) {
      // Re-throw or silently pass if already present
      rethrow;
    }
  }

  /// Upserts from a [MovieDetails] object.
  Future<void> upsertFromDetails(MovieDetails details) async {
    final movie = Movie(
      id: details.id,
      title: details.title,
      posterPath: details.posterPath,
      releaseDate: details.releaseDate,
      voteAverage: details.voteAverage,
    );
    await upsertMovie(movie);
  }
}
