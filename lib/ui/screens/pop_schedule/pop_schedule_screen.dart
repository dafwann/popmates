import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/result/result.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../data/models/ticket_card.dart';
import '../../../providers/ticket_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/skeleton_list.dart';
import '../../widgets/ticket_card_widget.dart';

/// 07 Pop Schedule — Frames 07a-07o.
///
/// Shows accepted plans and finished-unreviewed plans for the current user.
/// Calendar with event dots, type filter chips, cancel/finish flows.
class PopScheduleScreen extends StatefulWidget {
  const PopScheduleScreen({super.key, this.showSuccessSnackbar});

  /// If not null, a "Plan tersimpan" or custom snackbar is shown after first build.
  final String? showSuccessSnackbar;

  @override
  State<PopScheduleScreen> createState() => _PopScheduleScreenState();
}

class _PopScheduleScreenState extends State<PopScheduleScreen> {
  // ─── Calendar state ────────────────────────────────────────────────────
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  // ─── Filter state ──────────────────────────────────────────────────────
  /// 'all' | 'personal' | 'group'
  String _typeFilter = 'all';

  // ─── Finish loading state (per planId) ────────────────────────────────
  final Set<String> _finishingPlanIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TicketProvider>().refresh();
      if (widget.showSuccessSnackbar != null) {
        _showSnackbar(widget.showSuccessSnackbar!);
      }
    });
  }

  // ─── Helpers ──────────────────────────────────────────────────────────

  void _showSnackbar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontFamily: 'BricolageGrotesque')),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  List<TicketCard> _applyFilters(List<TicketCard> schedule) {
    var result = schedule;

    // Type filter
    if (_typeFilter != 'all') {
      result = result.where((t) => t.planType == _typeFilter).toList();
    }

    // Day filter (from calendar selection)
    if (_selectedDay != null) {
      result = result.where((t) {
        final local = t.startAt.toLocal();
        return local.year == _selectedDay!.year &&
            local.month == _selectedDay!.month &&
            local.day == _selectedDay!.day;
      }).toList();
    }

    return result;
  }

  /// Dates that have at least one schedule ticket, used for calendar dots.
  Map<DateTime, List<TicketCard>> _buildEventMap(List<TicketCard> tickets) {
    final map = <DateTime, List<TicketCard>>{};
    for (final t in tickets) {
      final local = t.startAt.toLocal();
      final key = DateTime(local.year, local.month, local.day);
      map.putIfAbsent(key, () => []).add(t);
    }
    return map;
  }

  // ─── Cancel flow ──────────────────────────────────────────────────────

  Future<void> _onCancel(BuildContext ctx, TicketCard ticket) async {
    final provider = ctx.read<TicketProvider>();
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dCtx) => _CancelDialog(movieTitle: ticket.movieTitle),
    );
    if (confirmed != true) return;
    if (!mounted) return;

    final result = await provider.cancelPlan(ticket.planId);
    if (!mounted) return;

    result.fold(
      (_) => _showSnackbar('Plan canceled'),
      (msg) => _showSnackbar(msg),
    );
  }

  // ─── Finish flow ──────────────────────────────────────────────────────

  Future<void> _onFinish(BuildContext ctx, TicketCard ticket) async {
    final provider = ctx.read<TicketProvider>();
    setState(() => _finishingPlanIds.add(ticket.planId));

    final result = await provider.finishPlan(ticket.planId);

    if (!mounted) return;
    setState(() => _finishingPlanIds.remove(ticket.planId));

    result.fold(
      (_) {
        // 07i: card disappears from schedule (refresh done inside provider)
        // No explicit snackbar in Figma 07i
      },
      // 07k: "Belum jam tayang (cek jam server)"
      (msg) => _showSnackbar(msg),
    );
  }

  // ─── Review navigation ────────────────────────────────────────────────

  void _onReview(BuildContext ctx, TicketCard ticket) {
    final movie = Movie(
      id: ticket.movieId,
      title: ticket.movieTitle,
      posterPath: ticket.posterPath,
      releaseDate: ticket.releaseDate,
      voteAverage: 0.0,
    );
    ctx.push(
      Routes.writeReview,
      extra: {
        'movie': movie,
        'planId': ticket.planId,
        'planType': ticket.planType,
        'subtitle': ticket.location != null && ticket.location!.isNotEmpty
            ? '${ticket.movieTitle} · ${ticket.location}'
            : ticket.movieTitle,
      },
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<TicketProvider>(
          builder: (ctx, provider, _) {
            return RefreshIndicator(
              color: AppColors.red,
              onRefresh: () => provider.refresh(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Header ─────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pop Schedule',
                            style: Theme.of(ctx)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                          ),
                          // New Plan FAB-style button
                          GestureDetector(
                            onTap: () => ctx.push(Routes.createPlan),
                            child: Container(
                              height: 36,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: AppColors.red,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'New Plan',
                                style: TextStyle(
                                  fontFamily: 'BricolageGrotesque',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // ── Calendar (always shown, even during loading) ────
                  SliverToBoxAdapter(
                    child: _buildCalendar(ctx, provider),
                  ),

                  // ── Legend ─────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                      child: Row(
                        children: [
                          _LegendDot(color: AppColors.butter),
                          const SizedBox(width: 6),
                          Text('Personal',
                              style: TextStyle(
                                fontFamily: 'BricolageGrotesque',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.muted,
                              )),
                          const SizedBox(width: 16),
                          _LegendDot(color: AppColors.red),
                          const SizedBox(width: 6),
                          Text('Group',
                              style: TextStyle(
                                fontFamily: 'BricolageGrotesque',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.muted,
                              )),
                        ],
                      ),
                    ),
                  ),

                  // ── List header + filter chips ─────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                      child: Row(
                        children: [
                          Text(
                            'Upcoming',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink,
                                ),
                          ),
                          const Spacer(),
                          _FilterChip(
                            label: 'All',
                            selected: _typeFilter == 'all',
                            onTap: () => setState(() => _typeFilter = 'all'),
                          ),
                          const SizedBox(width: 6),
                          _FilterChip(
                            label: 'Personal',
                            selected: _typeFilter == 'personal',
                            onTap: () =>
                                setState(() => _typeFilter = 'personal'),
                          ),
                          const SizedBox(width: 6),
                          _FilterChip(
                            label: 'Group',
                            selected: _typeFilter == 'group',
                            onTap: () =>
                                setState(() => _typeFilter = 'group'),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 12)),

                  // ── Content ────────────────────────────────────────
                  _buildContent(ctx, provider),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildCalendar(BuildContext ctx, TicketProvider provider) {
    final eventMap = _buildEventMap(provider.scheduleTickets);

    return TableCalendar<TicketCard>(
      firstDay: DateTime.utc(2020),
      lastDay: DateTime.utc(2030),
      focusedDay: _focusedDay,
      selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
      calendarFormat: CalendarFormat.month,
      startingDayOfWeek: StartingDayOfWeek.sunday,
      headerStyle: HeaderStyle(
        formatButtonVisible: false,
        titleCentered: true,
        titleTextStyle: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: AppColors.ink,
        ),
        leftChevronIcon: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
            color: Colors.white,
          ),
          child: const Icon(Icons.chevron_left, color: AppColors.ink, size: 18),
        ),
        rightChevronIcon: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.line),
            color: Colors.white,
          ),
          child: const Icon(Icons.chevron_right, color: AppColors.ink, size: 18),
        ),
      ),
      daysOfWeekStyle: const DaysOfWeekStyle(
        weekdayStyle: TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: AppColors.muted,
        ),
        weekendStyle: TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w700,
          fontSize: 11,
          color: AppColors.muted,
        ),
      ),
      calendarStyle: CalendarStyle(
        defaultTextStyle: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppColors.ink,
        ),
        weekendTextStyle: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: AppColors.ink,
        ),
        outsideDaysVisible: false,
        todayDecoration: const BoxDecoration(
          color: AppColors.red,
          shape: BoxShape.circle,
        ),
        todayTextStyle: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: Colors.white,
        ),
        selectedDecoration: const BoxDecoration(
          color: AppColors.red,
          shape: BoxShape.circle,
        ),
        selectedTextStyle: const TextStyle(
          fontFamily: 'BricolageGrotesque',
          fontWeight: FontWeight.w700,
          fontSize: 13,
          color: Colors.white,
        ),
        markerDecoration: const BoxDecoration(
          color: AppColors.red,
          shape: BoxShape.circle,
        ),
        markersMaxCount: 2,
        markerSize: 5,
      ),
      eventLoader: (day) {
        final key = DateTime(day.year, day.month, day.day);
        return eventMap[key] ?? [];
      },
      calendarBuilders: CalendarBuilders(
        // Custom marker to show personal(butter) or group(red) dots
        markerBuilder: (context, day, events) {
          if (events.isEmpty) return const SizedBox.shrink();
          final key = DateTime(day.year, day.month, day.day);
          final tickets = eventMap[key] ?? [];
          final hasPersonal =
              tickets.any((t) => t.planType == 'personal');
          final hasGroup = tickets.any((t) => t.planType == 'group');
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (hasPersonal)
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: const BoxDecoration(
                    color: AppColors.butter,
                    shape: BoxShape.circle,
                  ),
                ),
              if (hasGroup)
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: const BoxDecoration(
                    color: AppColors.red,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          );
        },
      ),
      onDaySelected: (selected, focused) {
        setState(() {
          // Toggle selection — tap same day again to deselect (show all)
          if (isSameDay(_selectedDay, selected)) {
            _selectedDay = null;
          } else {
            _selectedDay = selected;
          }
          _focusedDay = focused;
        });
      },
      onPageChanged: (focused) {
        setState(() {
          _focusedDay = focused;
          _selectedDay = null; // Clear day selection when month changes
        });
      },
    );
  }

  Widget _buildContent(BuildContext ctx, TicketProvider provider) {
    // 07m: Loading skeleton
    if (provider.isLoading) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: SkeletonList(
            itemCount: 3,
            itemBuilder: (_, __) => Container(
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
      );
    }

    // 07o: Error + Retry
    if (provider.error != null) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ErrorRetry(
            message: provider.error!,
            onRetry: () => provider.refresh(),
          ),
        ),
      );
    }

    final filtered = _applyFilters(provider.scheduleTickets);

    // 07n / 07f: Empty state
    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: _selectedDay != null
              // 07f: Date selected but no plans
              ? const Column(
                  children: [
                    EmptyState(
                      icon: Icons.event_busy_outlined,
                      message: 'No plans',
                      subtitle: 'No plans on this date.',
                    ),
                  ],
                )
              // 07n: No plans at all
              : Column(
                  children: [
                    const EmptyState(
                      icon: Icons.movie_filter_outlined,
                      message: 'No plans yet',
                      subtitle:
                          'Accepted plans and unreviewed finished\nmovies appear here.',
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: () => ctx.push(Routes.createPlan),
                      child: Container(
                        height: 44,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 32),
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Plan Movie Time',
                          style: TextStyle(
                            fontFamily: 'BricolageGrotesque',
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      );
    }

    // Normal list
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (ctx, index) {
          final ticket = filtered[index];
          return TicketCardWidget(
            ticket: ticket,
            isScheduleContext: true,
            isFinishLoading: _finishingPlanIds.contains(ticket.planId),
            onCancel: () => _onCancel(ctx, ticket),
            onFinish: () => _onFinish(ctx, ticket),
            onReview: () => _onReview(ctx, ticket),
          );
        },
        childCount: filtered.length,
      ),
    );
  }
}

// ─── Filter chip ──────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 26,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.red : Colors.white,
          border: Border.all(
            color: selected ? AppColors.red : AppColors.line,
          ),
          borderRadius: BorderRadius.circular(13),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'BricolageGrotesque',
            fontWeight: FontWeight.w600,
            fontSize: 11,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

// ─── Calendar legend dot ──────────────────────────────────────────────────────

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

// ─── Cancel confirmation dialog (07g) ─────────────────────────────────────────

class _CancelDialog extends StatelessWidget {
  const _CancelDialog({required this.movieTitle});
  final String movieTitle;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cancel plan?',
              style: TextStyle(
                fontFamily: 'BricolageGrotesque',
                fontWeight: FontWeight.w700,
                fontSize: 18,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Plan for $movieTitle will be canceled.\nIf you are the host, this cancels for all members.',
              style: const TextStyle(
                fontFamily: 'BricolageGrotesque',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(false),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Keep it',
                        style: TextStyle(
                          fontFamily: 'BricolageGrotesque',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(true),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.red,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Cancel plan',
                        style: TextStyle(
                          fontFamily: 'BricolageGrotesque',
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: Colors.white,
                        ),
                      ),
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
}
