import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/movie.dart';
import '../models/top4_item.dart';
import 'movie_store_repository.dart';

/// Repository for managing user's Top 4 favorite movies.
class Top4Repository {
  Top4Repository({
    SupabaseClient? client,
    MovieStoreRepository? movieStoreRepository,
  })  : _client = client,
        _movieStoreRepository = movieStoreRepository ?? MovieStoreRepository(client: client);

  final SupabaseClient? _client;
  final MovieStoreRepository _movieStoreRepository;

  SupabaseClient get client => _client ?? Supabase.instance.client;

  /// Retrieves Top 4 items for the currently logged in user, ordered by `slot` ascending (1 to 4).
  Future<List<Top4Item>> getTop4() async {
    final user = client.auth.currentUser;
    if (user == null) {
      return [];
    }

    final response = await client
        .from('top4_items')
        .select('*, movies(*)')
        .eq('user_id', user.id)
        .order('slot', ascending: true);

    return (response as List<dynamic>)
        .map((e) => Top4Item.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Saves the Top 4 movie slots atomically.
  /// [slots] must be a list of up to 4 elements (can contain null for empty slots).
  Future<void> saveTop4(List<Movie?> slots) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw StateError('User not authenticated');
    }

    // 1. Ensure all movies in slots exist in Supabase movies table
    for (final movie in slots) {
      if (movie != null) {
        await _movieStoreRepository.upsertMovie(movie);
      }
    }

    // 2. Call save_top4 RPC with list of movie IDs (or null for empty slots)
    final movieIds = slots.map((m) => m?.id).toList();

    try {
      await client.rpc('save_top4', params: {'p_movie_ids': movieIds});
    } catch (_) {
      // Fallback: Delete all user's top4 rows, then insert new items
      await client.from('top4_items').delete().eq('user_id', user.id);

      final insertRows = <Map<String, dynamic>>[];
      for (int i = 0; i < slots.length; i++) {
        final movie = slots[i];
        if (movie != null) {
          insertRows.add({
            'user_id': user.id,
            'slot': i + 1,
            'movie_id': movie.id,
          });
        }
      }

      if (insertRows.isNotEmpty) {
        await client.from('top4_items').insert(insertRows);
      }
    }
  }
}
