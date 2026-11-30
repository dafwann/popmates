import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../providers/bucket_provider.dart';
import '../../../providers/review_provider.dart';
import '../../../providers/top4_provider.dart';
import '../../widgets/bucket_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/movie_search_picker.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/ticket_card_widget.dart';
import '../../widgets/top4_grid.dart';

/// Screen 06: Popcorn Bucket Screen.
/// Contains 3 tabs:
/// - Bucket (Want to watch list) - FR-14
/// - Top 4 (Favorite movies) - FR-15
/// - Journal (Watched movies) - Deferred to Phase 7
class BucketScreen extends StatefulWidget {
  const BucketScreen({
    super.key,
    this.initialTab = 0,
  });

  final int initialTab;

  @override
  State<BucketScreen> createState() => _BucketScreenState();
}

class _BucketScreenState extends State<BucketScreen> {
  late int _selectedTab;
  bool _isOpeningPicker = false;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BucketProvider>().loadBucket();
      context.read<Top4Provider>().loadTop4();
      context.read<ReviewProvider>().refreshJournal();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Screen Header: Title "Popcorn Bucket"
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
              child: Text(
                'Popcorn Bucket',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),

            // Tab Switcher Pill: Bucket | Top 4 | Journal
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _buildTabBar(),
            ),

            const SizedBox(height: 16),

            // Tab Content
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  _buildBucketTab(),
                  _buildTop4Tab(),
                  _buildJournalTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TAB BAR ─────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.warmGray,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _buildTabItem(title: 'Bucket', index: 0),
          _buildTabItem(title: 'Top 4', index: 1),
          _buildTabItem(title: 'Journal', index: 2),
        ],
      ),
    );
  }

  Widget _buildTabItem({required String title, required int index}) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
          if (index == 2) {
            context.read<ReviewProvider>().refreshJournal();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? AppColors.red : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }

  // ─── TAB 1: BUCKET (WANT TO WATCH) ──────────────────────────────────────

  Widget _buildBucketTab() {
    final provider = context.watch<BucketProvider>();

    if (provider.isLoading) {
      return Skeletonizer(
        child: ListView.builder(
          padding: const EdgeInsets.only(top: 8),
          itemCount: 4,
          itemBuilder: (context, index) => Container(
            height: 96,
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      );
    }

    if (provider.errorMessage != null && provider.items.isEmpty) {
      return ErrorRetry(
        message: 'Failed to load\n${provider.errorMessage}',
        onRetry: () => provider.loadBucket(),
      );
    }

    if (provider.items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Popcorn Mascot Icon
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: AppColors.cream,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.local_movies_rounded,
                  size: 44,
                  color: AppColors.red,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Your bucket is empty',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tap "Plan to watch" on a movie page\nto save it here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 210,
                child: PillButton(
                  label: 'Browse movies',
                  onPressed: () {
                    // Navigate to Search tab
                    context.go(Routes.search);
                  },
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: () => provider.loadBucket(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Subheader: "Want to watch" and count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Want to watch',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '${provider.items.length} ${provider.items.length == 1 ? "film" : "films"}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: provider.items.length,
              itemBuilder: (context, index) {
                final item = provider.items[index];
                return BucketCard(item: item);
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: TOP 4 ────────────────────────────────────────────────────────

  Widget _buildTop4Tab() {
    final top4Provider = context.watch<Top4Provider>();

    if (top4Provider.isLoading) {
      return Skeletonizer(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (top4Provider.errorMessage != null && !top4Provider.isEditMode && top4Provider.isEmpty) {
      return ErrorRetry(
        message: 'Failed to load\n${top4Provider.errorMessage}',
        onRetry: () => top4Provider.loadTop4(),
      );
    }

    final isEdit = top4Provider.isEditMode;

    return RefreshIndicator(
      color: AppColors.red,
      onRefresh: isEdit ? () async {} : () => top4Provider.loadTop4(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Action Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!isEdit)
                  const Text(
                    'Top 4',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  )
                else
                  TextButton(
                    onPressed: () => top4Provider.cancelEditMode(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                  ),

                if (!isEdit)
                  TextButton(
                    onPressed: () => top4Provider.enterEditMode(),
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.red,
                      ),
                    ),
                  )
                else
                  ElevatedButton(
                    onPressed: top4Provider.isSaving
                        ? null
                        : () async {
                            final ok = await top4Provider.saveChanges();
                            if (mounted && !ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    top4Provider.errorMessage ?? 'Failed to save. Please try again.',
                                  ),
                                  backgroundColor: AppColors.red,
                                ),
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.red,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      minimumSize: const Size(0, 36),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      elevation: 0,
                    ),
                    child: top4Provider.isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // Top 4 Grid 2x2
            Top4Grid(
              slots: top4Provider.currentSlots,
              isEditMode: isEdit,
              onTapEmptySlot: (slotIndex) async {
                if (_isOpeningPicker) return;
                _isOpeningPicker = true;
                final wasEditMode = isEdit;

                try {
                  // If not in edit mode yet, entering empty slot automatically enters edit mode
                  if (!wasEditMode) {
                    top4Provider.enterEditMode();
                  }

                  // Collect excluded movie IDs from other slots to prevent duplicates (FR-15 / 06o)
                  final excludedIds = <int>[];
                  for (int i = 0; i < top4Provider.currentSlots.length; i++) {
                    if (i != slotIndex && top4Provider.currentSlots[i] != null) {
                      excludedIds.add(top4Provider.currentSlots[i]!.id);
                    }
                  }

                  final selectedMovie = await MovieSearchPicker.showModal(
                    context,
                    title: 'Choose Movie for Slot ${slotIndex + 1}',
                    excludedMovieIds: excludedIds,
                  );

                  if (selectedMovie != null && mounted) {
                    final added = top4Provider.setSlot(slotIndex, selectedMovie);
                    if (!added) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Movie is already in Top 4'),
                          backgroundColor: AppColors.brightRed,
                        ),
                      );
                    } else if (!wasEditMode) {
                      // Auto-persist immediately to Supabase when adding directly from view mode
                      final ok = await top4Provider.saveChanges();
                      if (mounted && !ok) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              top4Provider.errorMessage ?? 'Failed to save. Please try again.',
                            ),
                            backgroundColor: AppColors.red,
                          ),
                        );
                      }
                    }
                  } else if (!wasEditMode && mounted) {
                    top4Provider.cancelEditMode();
                  }
                } finally {
                  _isOpeningPicker = false;
                }
              },
              onClearSlot: (slotIndex) {
                top4Provider.clearSlot(slotIndex);
              },
              onReorder: (oldIndex, newIndex) {
                top4Provider.reorderSlots(oldIndex, newIndex);
              },
            ),

            // Helper text in Edit Mode (06h, 06j)
            if (isEdit) ...[
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'Tap x to clear · press and drag to reorder',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── TAB 3: JOURNAL (FR-16, UC10, frames 06q-06t) ────────────────────────

  Widget _buildJournalTab() {
    final journalProvider = context.watch<ReviewProvider>();

    if (journalProvider.isLoadingJournal) {
      return _buildJournalSkeleton();
    }

    if (journalProvider.journalError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ErrorRetry(
            message: journalProvider.journalError!,
            onRetry: () => context.read<ReviewProvider>().refreshJournal(),
          ),
        ),
      );
    }

    final tickets = journalProvider.journalTickets;

    if (tickets.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.movie_filter_outlined,
          message: 'No watch history yet',
          subtitle: 'Finished plans and watched movies will appear here.',
        ),
      );
    }

    final filmCount = tickets.length;
    final countText = '$filmCount ${filmCount == 1 ? 'film' : 'films'}';

    return RefreshIndicator(
      onRefresh: () => context.read<ReviewProvider>().refreshJournal(),
      color: AppColors.red,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 24),
        itemCount: tickets.length + 1,
        separatorBuilder: (_, index) =>
            index == 0 ? const SizedBox(height: 12) : const SizedBox(height: 4),
        itemBuilder: (context, index) {
          if (index == 0) {
            // Journal Header Row: "Journal" and count
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Journal',
                    style: TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    countText,
                    style: const TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            );
          }

          final ticket = tickets[index - 1];
          final movie = Movie(
            id: ticket.movieId,
            title: ticket.movieTitle,
            posterPath: ticket.posterPath,
            releaseDate: ticket.releaseDate,
            voteAverage: 0.0,
          );

          final isSolo = ticket.planType == 'solo';
          return TicketCardWidget(
            ticket: ticket,
            isScheduleContext: false,
            onTap: () {
              if (isSolo) {
                context.push(
                  Routes.matesReview,
                  extra: {
                    'movie': movie,
                    'planId': null,
                    'isGroup': false,
                    'subtitle': 'Watched before',
                  },
                );
              } else {
                context.push(Routes.popPassPath(ticket.planId));
              }
            },
            onReview: () {
              context.push(
                Routes.writeReview,
                extra: {
                  'movie': movie,
                  'planId': isSolo ? null : ticket.planId,
                  'planType': isSolo ? null : ticket.planType,
                  'subtitle': isSolo
                      ? 'Watched before'
                      : (ticket.location != null
                          ? '${ticket.movieTitle} · ${ticket.location}'
                          : null),
                },
              );
            },
            onSeeReview: () {
              context.push(
                Routes.matesReview,
                extra: {
                  'movie': movie,
                  'planId': isSolo ? null : ticket.planId,
                  'isGroup': !isSolo && ticket.planType == 'group',
                  'subtitle': isSolo
                      ? 'Watched before'
                      : (ticket.location != null
                          ? '${ticket.movieTitle} · ${ticket.location}'
                          : null),
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildJournalSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 80,
                  height: 20,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  width: 50,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(3, (_) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Container(
                  height: 140,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
