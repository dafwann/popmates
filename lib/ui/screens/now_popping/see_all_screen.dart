import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/discover_provider.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/movie_card.dart';
import '../../widgets/skeleton_list.dart';

class SeeAllScreen extends StatefulWidget {
  const SeeAllScreen({super.key});

  @override
  State<SeeAllScreen> createState() => _SeeAllScreenState();
}

class _SeeAllScreenState extends State<SeeAllScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiscoverProvider>().initSeeAll();
    });

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<DiscoverProvider>().loadMoreSeeAll();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final discover = context.watch<DiscoverProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Now Popping',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            Text(
              discover.activeVibes.isNotEmpty
                  ? discover.currentSectionTitle
                  : 'Trending this week',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
      ),
      body: _buildBody(context, discover),
    );
  }

  Widget _buildBody(BuildContext context, DiscoverProvider discover) {
    if (discover.isLoadingSeeAll) {
      return SkeletonList(
        itemCount: 6,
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

    if (discover.seeAllError != null) {
      return ErrorRetry(
        message: discover.seeAllError!,
        onRetry: () => discover.initSeeAll(),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: discover.seeAllMovies.length + (discover.isLoadingMoreSeeAll ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == discover.seeAllMovies.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Memuat halaman berikutnya…',
                    style: TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          );
        }

        final movie = discover.seeAllMovies[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: MovieCard(
            movie: movie,
            variant: MovieCardVariant.listRow,
            onTap: () => context.push('/movie/${movie.id}'),
          ),
        );
      },
    );
  }
}
