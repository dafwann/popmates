import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/router.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/movie.dart';
import '../../data/tmdb/genre_mapping.dart';
import '../../providers/search_provider.dart';
import 'empty_state.dart';
import 'error_retry.dart';
import 'movie_card.dart';
import 'pill_field.dart';
import 'skeleton_list.dart';

/// Reusable MovieSearchPicker component (SRS NFR-05).
/// Used in:
/// - Screen 04: Search
/// - Screen 06: Popcorn Bucket (Top 4 selection)
/// - Screen 08: Create Plan (Movie selection)
class MovieSearchPicker extends StatefulWidget {
  const MovieSearchPicker({
    super.key,
    this.onSelect,
    this.selectedMovieId,
    this.isModal = false,
    this.title = 'Search',
    this.excludedMovieIds = const [],
  });

  /// Called when a movie is selected. If null, tapping navigates to Movie Details.
  final ValueChanged<Movie>? onSelect;

  /// ID of currently selected movie (e.g. for Top 4 or Create Plan)
  final int? selectedMovieId;

  /// Whether this is displayed as a bottom sheet / modal
  final bool isModal;

  final String title;

  /// Movie IDs that are excluded (e.g. already in other Top 4 slots)
  final List<int> excludedMovieIds;

  /// Helper to show this picker as a modal bottom sheet
  static Future<Movie?> showModal(
    BuildContext context, {
    String title = 'Choose a movie',
    int? selectedMovieId,
    List<int> excludedMovieIds = const [],
  }) {
    var hasPopped = false;
    return showModalBottomSheet<Movie>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.9,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: MovieSearchPicker(
            title: title,
            isModal: true,
            selectedMovieId: selectedMovieId,
            excludedMovieIds: excludedMovieIds,
            onSelect: (movie) {
              if (hasPopped) return;
              hasPopped = true;
              final nav = Navigator.of(ctx);
              if (nav.canPop()) {
                nav.pop(movie);
              }
            },
          ),
        ),
      ),
    );
  }

  @override
  State<MovieSearchPicker> createState() => _MovieSearchPickerState();
}

class _MovieSearchPickerState extends State<MovieSearchPicker> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final searchProvider = context.watch<SearchProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.isModal
          ? AppBar(
              title: Text(widget.title),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Input Field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: PillField(
                controller: _controller,
                hint: 'Find a movie...',
                textInputAction: TextInputAction.search,
                onChanged: (val) => searchProvider.onQueryChanged(val),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 20),
                        onPressed: () {
                          _controller.clear();
                          searchProvider.onQueryChanged('');
                        },
                      )
                    : const Icon(Icons.search_rounded, color: AppColors.muted),
              ),
            ),

            // Genre Filter Chips (All, Sci-Fi, Animation, Comedy)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: SearchGenreFilter.values.map((f) {
                  final isSelected = searchProvider.currentFilter == f;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => searchProvider.setFilter(f),
                        borderRadius: BorderRadius.circular(100),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          constraints: const BoxConstraints(minHeight: 38),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.red : AppColors.warmGray,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Text(
                            f.label,
                            style: TextStyle(
                              color: isSelected ? Colors.white : AppColors.ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 8),

            // Results count or paging indicator
            if (searchProvider.hasSearched && !searchProvider.isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(
                  '${searchProvider.movies.length} movies',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ),

            // Main Content Area
            Expanded(
              child: _buildContent(context, searchProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, SearchProvider provider) {
    if (provider.isLoading) {
      return SkeletonList(
        itemCount: 5,
        itemBuilder: (_, __) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 96,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      );
    }

    if (provider.error != null) {
      return ErrorRetry(
        message: 'Failed to load movies.\n${provider.error}',
        onRetry: () => provider.retry(),
      );
    }

    if (!provider.hasSearched) {
      return const EmptyState(
        icon: Icons.search_rounded,
        message: 'Find your next movie',
        subtitle: 'Type a movie title, then filter by genre.',
      );
    }

    if (provider.movies.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.movie_filter_outlined, size: 56, color: AppColors.muted),
              const SizedBox(height: 12),
              const Text(
                'No movies found',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'No results for "${provider.query}" in ${provider.currentFilter.label}.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              if (provider.currentFilter != SearchGenreFilter.all)
                TextButton(
                  onPressed: () => provider.clearFilter(),
                  child: const Text('Clear filter', style: TextStyle(color: AppColors.red)),
                ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: provider.movies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final movie = provider.movies[index];
        final isSelected = widget.selectedMovieId == movie.id;
        final isExcluded = widget.excludedMovieIds.contains(movie.id);

        return MovieCard(
          movie: movie,
          variant: MovieCardVariant.listRow,
          trailing: isExcluded
              ? const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Text(
                    'Already in Top 4',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                )
              : isSelected
                  ? const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(Icons.check_circle_rounded, color: AppColors.green),
                    )
                  : null,
          onTap: isExcluded
              ? () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: const [
                          Icon(Icons.info_outline_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text('Movie is already in Top 4'),
                        ],
                      ),
                      backgroundColor: AppColors.brightRed,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                }
              : () {
                  if (widget.onSelect != null) {
                    widget.onSelect!(movie);
                  } else {
                    context.push(Routes.movieDetailsPath(movie.id));
                  }
                },
        );
      },
    );
  }
}
