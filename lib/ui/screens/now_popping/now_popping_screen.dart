import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/tmdb/genre_mapping.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/discover_provider.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/movie_card.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/popcorn_mascot.dart';

class NowPoppingScreen extends StatefulWidget {
  const NowPoppingScreen({super.key});

  @override
  State<NowPoppingScreen> createState() => _NowPoppingScreenState();
}

class _NowPoppingScreenState extends State<NowPoppingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<DiscoverProvider>();
      if (provider.trendingMovies.isEmpty) {
        provider.loadTrending();
      }
    });
  }

  String _getUsername(BuildContext context) {
    final username = context.watch<AuthProvider?>()?.currentUsername;
    if (username != null && username.isNotEmpty) return username;
    return 'Mates';
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();
    final username = _getUsername(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.red,
          onRefresh: () => discover.loadTrending(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Header (Greeting, NO bell icon - SRS Table 5) ─────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hi, $username',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "What's to Pop?",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      // Brand label
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: const Text(
                          'Popmates',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── 2. "Find a movie..." Search trigger ─────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GestureDetector(
                    onTap: () => context.push('/search'),
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: AppColors.warmGray,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.search_rounded, color: AppColors.muted, size: 20),
                          SizedBox(width: 12),
                          Text(
                            'Find a movie...',
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── 3. Banner "Plan Movie Time" (SRS FR-10) ────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.red.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'ADMIT · MATES',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'Big stories.\nBetter together.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              width: 86,
                              height: 86,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Transform.rotate(
                                angle: 0.06,
                                child: const PopcornMascot(
                                  width: 58,
                                  height: 70,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 42,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.red,
                              shape: const StadiumBorder(),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              elevation: 0,
                            ),
                            onPressed: () =>
                                context.push('/schedule/create-plan'),
                            child: const Text(
                              'Plan Movie Time',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // ── 4. Main Section Title & "See all" ───────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        discover.currentSectionTitle,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/popping/see-all'),
                        child: const Text(
                          'See all',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                // Horizontal Movie List
                _buildMovieList(context, discover),

                const SizedBox(height: 28),

                // ── 5. Pick a vibe (SRS FR-08) ──────────────────────────────
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Pick a vibe',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: VibeChip.values.map((v) {
                      final isActive = discover.activeVibes.contains(v);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => discover.toggleVibe(v),
                            borderRadius: BorderRadius.circular(100),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              constraints: const BoxConstraints(minHeight: 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: isActive ? AppColors.red : AppColors.warmGray,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: Text(
                                v.label,
                                style: TextStyle(
                                  color: isActive ? Colors.white : AppColors.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 28),

                // ── 6. Can't decide (SRS FR-09) ─────────────────────────────
                _buildCantDecideSection(context, discover),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMovieList(BuildContext context, DiscoverProvider discover) {
    final textScaler = MediaQuery.textScalerOf(context);
    const cardWidth = 140.0;
    const posterHeight = cardWidth * 1.5; // 210.0
    // Dynamic text block height calculated to prevent bottom overflow at any font scale
    final textBlockHeight = 6 + textScaler.scale(20) + 2 + textScaler.scale(18) + 16;
    final listHeight = posterHeight + textBlockHeight;

    if (discover.isLoadingCurrent) {
      return SizedBox(
        height: listHeight,
        child: Skeletonizer(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: 4,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, __) => Container(
              width: cardWidth,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      );
    }

    if (discover.currentError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ErrorRetry(
          message: discover.currentError!,
          onRetry: () => discover.activeVibes.isNotEmpty
              ? discover.toggleVibe(discover.activeVibes.first)
              : discover.loadTrending(),
        ),
      );
    }

    final movies = discover.currentMovies;
    if (movies.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Text('No movies found for this category.'),
      );
    }

    return SizedBox(
      height: listHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: movies.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final m = movies[index];
          return MovieCard(
            movie: m,
            width: cardWidth,
            onTap: () => context.push('/movie/${m.id}'),
          );
        },
      ),
    );
  }

  Widget _buildCantDecideSection(BuildContext context, DiscoverProvider discover) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.casino_rounded, color: AppColors.red, size: 24),
                const SizedBox(width: 8),
                const Text(
                  "Can't decide?",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Let us pick a random great movie for your movie time.',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 16),

            if (discover.isLoadingCantDecide)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(color: AppColors.red),
                ),
              )
            else if (discover.cantDecideMovie != null) ...[
              MovieCard(
                movie: discover.cantDecideMovie!,
                variant: MovieCardVariant.listRow,
                onTap: () => context.push('/movie/${discover.cantDecideMovie!.id}'),
              ),
              const SizedBox(height: 12),
              PillButton(
                label: 'Shuffle again',
                isOutlined: true,
                onPressed: () => discover.loadCantDecide(),
              ),
            ] else ...[
              if (discover.cantDecideError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    discover.cantDecideError!,
                    style: const TextStyle(color: AppColors.brightRed, fontSize: 12),
                  ),
                ),
              PillButton(
                label: "Roll a movie",
                onPressed: () => discover.loadCantDecide(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
