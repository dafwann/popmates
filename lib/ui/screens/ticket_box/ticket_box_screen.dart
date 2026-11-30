import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/result/result.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/ticket_card.dart';
import '../../../providers/ticket_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/ticket_card_widget.dart';

/// 09 Ticket Box — Frames 09a-09l.
///
/// Displays all tickets of the current user with status filter tabs:
/// All, Pending, Accepted, Declined, Canceled, Finished.
/// Includes Pending count badge, realtime updates, and Accept/Decline action buttons.
class TicketBoxScreen extends StatefulWidget {
  const TicketBoxScreen({super.key});

  @override
  State<TicketBoxScreen> createState() => _TicketBoxScreenState();
}

class _TicketBoxScreenState extends State<TicketBoxScreen> {
  static const List<String> _tabs = [
    'All',
    'Pending',
    'Accepted',
    'Declined',
    'Canceled',
    'Finished',
  ];

  String _selectedTab = 'All';
  final Set<String> _inFlightPlanIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<TicketProvider>();
      provider.refresh();
      provider.startRealtimeSubscription();
    });
  }

  List<TicketCard> _filteredTickets(List<TicketCard> all) {
    var list = all;
    if (_selectedTab != 'All') {
      final status = _selectedTab.toLowerCase();
      list = list.where((t) => t.status == status).toList();
    }
    final sorted = List<TicketCard>.from(list);
    sorted.sort((a, b) {
      final aKey = a.planCreatedAt ?? a.startAt;
      final bKey = b.planCreatedAt ?? b.startAt;
      return bKey.compareTo(aKey);
    });
    return sorted;
  }

  Future<void> _handleRespond(
    BuildContext context,
    TicketCard ticket,
    bool accept,
  ) async {
    setState(() => _inFlightPlanIds.add(ticket.planId));
    final provider = context.read<TicketProvider>();
    final result = await provider.respondInvite(ticket.planId, accept);

    if (!mounted) return;
    setState(() => _inFlightPlanIds.remove(ticket.planId));

    result.fold(
      (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept ? 'Invitation accepted!' : 'Invitation declined',
              style: const TextStyle(fontFamily: 'BricolageGrotesque'),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: accept ? AppColors.green : AppColors.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      (errorMsg) {
        // Frame 09k toast: "Jam tayang sudah lewat, tidak bisa Accept"
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    errorMsg,
                    style: const TextStyle(
                      fontFamily: 'BricolageGrotesque',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.brightRed,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Consumer<TicketProvider>(
          builder: (ctx, provider, _) {
            final allTickets = provider.ticketBoxTickets;
            final filtered = _filteredTickets(allTickets);
            final pendingCount = provider.pendingCount;

            return RefreshIndicator(
              color: AppColors.red,
              onRefresh: () => provider.refresh(),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // ── Header Title ─────────────────────────────────────────
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                      child: Text(
                        'Ticket Box',
                        style: Theme.of(ctx).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                      ),
                    ),
                  ),

                  // ── Tab Filter Chips ─────────────────────────────────────
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 38,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        scrollDirection: Axis.horizontal,
                        itemCount: _tabs.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final tab = _tabs[index];
                          final isSelected = tab == _selectedTab;
                          final isPending = tab == 'Pending';

                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              GestureDetector(
                                onTap: () => setState(() => _selectedTab = tab),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppColors.red
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppColors.red
                                          : AppColors.line,
                                      width: 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    tab,
                                    style: TextStyle(
                                      fontFamily: 'BricolageGrotesque',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.ink,
                                    ),
                                  ),
                                ),
                              ),
                              // Red badge for Pending count (frames 09a, 09b, 09l)
                              if (isPending && pendingCount > 0)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.brightRed,
                                      shape: BoxShape.circle,
                                    ),
                                    constraints: const BoxConstraints(
                                      minWidth: 16,
                                      minHeight: 16,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$pendingCount',
                                      style: const TextStyle(
                                        fontFamily: 'BricolageGrotesque',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),

                  const SliverToBoxAdapter(child: SizedBox(height: 16)),

                  // ── Content Sliver ───────────────────────────────────────
                  if (provider.isLoading && allTickets.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _buildSkeleton(),
                    )
                  else if (provider.error != null && allTickets.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: ErrorRetry(
                        message: provider.error!,
                        onRetry: () => provider.refresh(),
                      ),
                    )
                  else if (filtered.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.confirmation_number_outlined,
                        message: 'No $_selectedTab tickets yet',
                        subtitle: _selectedTab == 'All'
                            ? 'No tickets available yet.'
                            : 'No $_selectedTab tickets yet.',
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final ticket = filtered[index];
                          final isInFlight = _inFlightPlanIds.contains(ticket.planId);

                          return TicketCardWidget(
                            ticket: ticket,
                            isScheduleContext: false,
                            isTicketBoxContext: true,
                            isFinishLoading: isInFlight,
                            onTap: () {
                              context.push(Routes.popPassPath(ticket.planId));
                            },
                            onAccept: () => _handleRespond(context, ticket, true),
                            onDecline: () => _handleRespond(context, ticket, false),
                          );
                        },
                        childCount: filtered.length,
                      ),
                    ),

                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    // 09h Skeleton loading
    return Skeletonizer(
      enabled: true,
      child: Column(
        children: List.generate(
          3,
          (i) => Container(
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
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
}
