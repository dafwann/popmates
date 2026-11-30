import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/bucket_provider.dart';
import '../../../providers/create_plan_provider.dart';
import '../../../providers/movie_details_provider.dart';
import '../../../providers/profile_provider.dart';
import '../../../providers/review_provider.dart';
import '../../../providers/ticket_provider.dart';
import '../../../providers/top4_provider.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/pill_button.dart';

/// Screen 14 Profile (Frames 14a-14g, SRS v2.1 Table 5 & FR-35).
///
/// Features:
/// - Avatar circle with username initial.
/// - Username (from `profiles`) and email (from auth session).
/// - Stats row: Watched (finished tickets count) and Reviews (plan reviews count).
/// - Top 4 row with poster slots and "Edit" button (navigates to Top 4 tab in Bucket).
/// - ACCOUNT DETAILS card: Username and Email.
/// - Log out button: confirmation dialog (14d) -> loading (14e) -> reset providers & redirect to Login.
/// - TMDB attribution notice at the bottom.
/// - Error state (14g) and Skeleton loading (14c).
/// - NO Reset password, Mates, name, bio, or Notifications (SRS v2.1 Table 5).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    context.read<ProfileProvider>().refreshProfile();
    context.read<Top4Provider>().loadTop4();
  }

  Future<void> _confirmLogOut(String username) async {
    final shouldLogOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Log out?',
                  style: TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'You will sign out of $username.\nYour session will end and return to Login.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: PillButton(
                        label: 'Stay',
                        isOutlined: true,
                        height: 44,
                        fontSize: 14,
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PillButton(
                        label: 'Log out',
                        height: 44,
                        fontSize: 14,
                        color: AppColors.red,
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!mounted) return;
    if (shouldLogOut == true) {
      final router = GoRouter.maybeOf(context);
      final messenger = ScaffoldMessenger.of(context);
      final authProvider = context.read<AuthProvider?>();
      final profileProvider = context.read<ProfileProvider>();
      final bucketProvider = context.read<BucketProvider?>();
      final top4Provider = context.read<Top4Provider?>();
      final createPlanProvider = context.read<CreatePlanProvider?>();
      final ticketProvider = context.read<TicketProvider?>();
      final reviewProvider = context.read<ReviewProvider?>();
      final movieDetailsProvider = context.read<MovieDetailsProvider?>();

      bool success = true;
      try {
        if (authProvider != null) {
          await authProvider.signOut();
        } else {
          success = await profileProvider.signOut();
        }
      } catch (_) {
        success = false;
      }

      if (!mounted) return;
      if (success) {
        bucketProvider?.reset();
        top4Provider?.reset();
        createPlanProvider?.reset();
        ticketProvider?.reset();
        reviewProvider?.reset();
        movieDetailsProvider?.reset();
        profileProvider.reset();
        router?.go(Routes.login);
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Failed to log out. Please try again.'),
            backgroundColor: AppColors.brightRed,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = context.watch<ProfileProvider>();
    final top4Provider = context.watch<Top4Provider>();

    if (profileProvider.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _buildSkeleton()),
      );
    }

    if (profileProvider.error != null && profileProvider.profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ErrorRetry(
                message: profileProvider.error!,
                onRetry: _loadData,
              ),
            ),
          ),
        ),
      );
    }

    final authProvider = context.watch<AuthProvider?>();
    final profile = profileProvider.profile ?? authProvider?.profile;
    final username = profile?.username ?? authProvider?.currentUsername ?? 'user';
    final email = authProvider?.currentUserEmail ?? profile?.email ?? '-';
    final initial = username.isNotEmpty ? username[0].toUpperCase() : 'U';
    final watched = profileProvider.watchedCount;
    final reviews = profileProvider.reviewsCount;
    final top4Slots = top4Provider.slots;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.red,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Avatar circle
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Username & Email
                Text(
                  username,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: const TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Stats Row: Watched & Reviews
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        count: watched.toString(),
                        label: 'Watched',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatCard(
                        count: reviews.toString(),
                        label: 'Reviews',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 3. Top 4 Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Top 4',
                      style: TextStyle(
                        fontFamily: 'Bricolage Grotesque',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        context.go(Routes.bucket);
                      },
                      child: const Text(
                        'Edit',
                        style: TextStyle(
                          fontFamily: 'Bricolage Grotesque',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 4 slots row (matching 14a / 14b)
                _buildTop4Row(top4Slots),
                const SizedBox(height: 24),

                // 4. ACCOUNT DETAILS card
                Align(
                  alignment: Alignment.centerLeft,
                  child: const Text(
                    'ACCOUNT DETAILS',
                    style: TextStyle(
                      fontFamily: 'Bricolage Grotesque',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      // Username row
                      Row(
                        children: [
                          const Icon(Icons.person_outline_rounded,
                              size: 18, color: AppColors.muted),
                          const SizedBox(width: 10),
                          const Text(
                            'Username',
                            style: TextStyle(
                              fontFamily: 'Bricolage Grotesque',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.muted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            username,
                            style: const TextStyle(
                              fontFamily: 'Bricolage Grotesque',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20, color: AppColors.line),
                      // Email row
                      Row(
                        children: [
                          const Icon(Icons.mail_outline_rounded,
                              size: 18, color: AppColors.muted),
                          const SizedBox(width: 10),
                          const Text(
                            'Email',
                            style: TextStyle(
                              fontFamily: 'Bricolage Grotesque',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.muted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            email,
                            style: const TextStyle(
                              fontFamily: 'Bricolage Grotesque',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 5. Log out button
                InkWell(
                  onTap: () => _confirmLogOut(username),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: AppColors.red,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Log out',
                          style: TextStyle(
                            fontFamily: 'Bricolage Grotesque',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // 7. TMDB Attribution
                const Text(
                  'This product uses the TMDB API but is not endorsed or certified by TMDB.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Bricolage Grotesque',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard({required String count, required String label}) {
    return Container(
      height: 66,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: const TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTop4Row(List<Movie?> slots) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(4, (index) {
        final movie = index < slots.length ? slots[index] : null;
        final slotNumber = index + 1;

        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: 76,
            height: 102,
            decoration: BoxDecoration(
              color: AppColors.warmGray,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Stack(
              children: [
                if (movie != null && movie.posterPath != null && movie.posterUrl != null)
                  Positioned.fill(
                    child: CachedNetworkImage(
                      imageUrl: movie.posterUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.line,
                        child: const Icon(Icons.movie, size: 24, color: AppColors.muted),
                      ),
                    ),
                  ),
                // Corner badge with slot number (1, 2, 3, 4)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: movie != null ? AppColors.red : AppColors.muted,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$slotNumber',
                      style: const TextStyle(
                        fontFamily: 'Bricolage Grotesque',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          children: [
            const CircleAvatar(radius: 44, backgroundColor: Colors.white),
            const SizedBox(height: 12),
            Container(width: 120, height: 22, color: Colors.white),
            const SizedBox(height: 6),
            Container(width: 160, height: 14, color: Colors.white),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(child: Container(height: 66, color: Colors.white)),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 66, color: Colors.white)),
              ],
            ),
            const SizedBox(height: 24),
            Container(height: 102, color: Colors.white),
            const SizedBox(height: 24),
            Container(height: 92, color: Colors.white),
          ],
        ),
      ),
    );
  }
}
