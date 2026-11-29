import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/bucket_item.dart';
import '../models/movie.dart';
import 'movie_store_repository.dart';

/// Repository for managing Popcorn Bucket ("Want to watch") items.
class BucketRepository {
  BucketRepository({
    SupabaseClient? client,
    MovieStoreRepository? movieStoreRepository,
  })  : _client = client,
        _movieStoreRepository = movieStoreRepository ?? MovieStoreRepository(client: client);

  final SupabaseClient? _client;
  final MovieStoreRepository _movieStoreRepository;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Retrieves all bucket items for the currently logged in user, ordered by `added_at` desc.
  Future<List<BucketItem>> getBucketItems() async {
    final user = client.auth.currentUser;
    if (user == null) {
      return [];
    }

    final response = await client
        .from('bucket_items')
        .select('*, movies(*)')
        .eq('user_id', user.id)
        .order('added_at', ascending: false);

    return (response as List<dynamic>)
        .map((e) => BucketItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Checks if a movie is already in user's bucket.
  Future<bool> isInBucket(int movieId) async {
    final user = client.auth.currentUser;
    if (user == null) return false;

    final response = await client
        .from('bucket_items')
        .select('movie_id')
        .eq('user_id', user.id)
        .eq('movie_id', movieId)
        .maybeSingle();

    return response != null;
  }

  /// Adds a movie to user's bucket.
  /// Upserts to `movies` table first, then adds to `bucket_items` ignoring duplicates.
  Future<void> addToBucket(Movie movie) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('User not authenticated');
    }

    // 1. Ensure movie exists in Supabase movies table
    await _movieStoreRepository.upsertMovie(movie);

    // 2. Insert into bucket_items
    await client.from('bucket_items').upsert(
      {
        'user_id': user.id,
        'movie_id': movie.id,
        'added_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'user_id, movie_id',
      ignoreDuplicates: true,
    );
  }

  /// Removes a movie from user's bucket.
  Future<void> removeFromBucket(int movieId) async {
    final user = client.auth.currentUser;
    if (user == null) return;

    await client
        .from('bucket_items')
        .delete()
        .eq('user_id', user.id)
        .eq('movie_id', movieId);
  }
}
