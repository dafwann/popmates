import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/ticket_rules.dart';
import '../../data/models/ticket_card.dart';
import 'state_badge.dart';

/// A single ticket card — ONE component used by Pop Schedule, Ticket Box, and Journal.
///
/// Background and text colours adapt to [ticket.status]:
///   pending  → Butter  (#FFD36A)
///   accepted → Green   (#3B7D62)  with light green fill (#E3F1EA)
///   declined → Red     (#E52B38)
///   canceled → WarmGray (#F4F1ED)
///   finished → Ink     (#292525)
///
/// Buttons are determined by [computeTicketActions] from ticket_rules.dart.
class TicketCardWidget extends StatelessWidget {
  const TicketCardWidget({
    super.key,
    required this.ticket,
    this.isScheduleContext = true,
    this.isTicketBoxContext = false,
    this.isFinishLoading = false,
    this.onTap,
    this.onCancel,
    this.onFinish,
    this.onReview,
    this.onSeeReview,
    this.onAccept,
    this.onDecline,
  });

  final TicketCard ticket;

  /// True when rendered in Pop Schedule, false in Ticket Box / Journal.
  final bool isScheduleContext;

  /// True when rendered in Ticket Box (only Accept/Decline actions shown).
  final bool isTicketBoxContext;

  /// True while finish RPC is in-flight (shows loading on Finish button).
  final bool isFinishLoading;

  /// Optional card tap callback (e.g. navigate to Pop Pass in Ticket Box).
  final VoidCallback? onTap;

  final VoidCallback? onCancel;
  final VoidCallback? onFinish;
  final VoidCallback? onReview;
  final VoidCallback? onSeeReview;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  // ─── Colour scheme per status ─────────────────────────────────────────────

  _CardScheme get _scheme {
    switch (ticket.status) {
      case 'accepted':
        return const _CardScheme(
          fill: Color(0xFFE3F1EA),
          border: AppColors.green,
          text: AppColors.ink,
          subtext: AppColors.muted,
          meta: AppColors.red,
        );
      case 'pending':
        return const _CardScheme(
          fill: Color(0xFFFFF5D9),
          border: AppColors.butter,
          text: AppColors.ink,
          subtext: AppColors.muted,
          meta: AppColors.red,
        );
      case 'declined':
        return const _CardScheme(
          fill: Color(0xFFFDE8E9),
          border: AppColors.brightRed,
          text: AppColors.ink,
          subtext: AppColors.muted,
          meta: AppColors.brightRed,
        );
      case 'canceled':
        return const _CardScheme(
          fill: AppColors.warmGray,
          border: AppColors.line,
          text: AppColors.muted,
          subtext: AppColors.muted,
          meta: AppColors.muted,
        );
      case 'finished':
        return const _CardScheme(
          fill: AppColors.ink,
          border: AppColors.ink,
          text: Colors.white,
          subtext: Color(0xFFBBB5B2),
          meta: Color(0xFFBBB5B2),
        );
      default:
        return const _CardScheme(
          fill: AppColors.warmGray,
          border: AppColors.line,
          text: AppColors.muted,
          subtext: AppColors.muted,
          meta: AppColors.muted,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = computeTicketActions(
      status: ticket.status,
      startAt: ticket.startAt,
      reviewed: ticket.reviewed,
      now: DateTime.now().toUtc(),
      isScheduleContext: isScheduleContext,
      isTicketBoxContext: isTicketBoxContext,
      role: ticket.role,
    );
    final showSeeReview =
        !isTicketBoxContext && ticket.status == 'finished' && ticket.reviewed;
    final scheme = _scheme;
    final localStart = ticket.startAt.toLocal();
    final dateStr = _formatCardDate(localStart);
    final timeStr = _formatCardTime(localStart);
    final metaLine = _buildMetaLine();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.fill,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: scheme.border, width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top row: poster + info ─────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Poster
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: _buildPoster(),
                  ),
                  const SizedBox(width: 12),
                  // Info column
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title + badge row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                ticket.movieTitle,
                                style: TextStyle(
                                  fontFamily: 'BricolageGrotesque',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: scheme.text,
                                  height: 1.2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            StateBadge(
                              status: StateBadge.fromString(ticket.status),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Date · time
                        _IconRow(
                          icon: Icons.access_time_rounded,
                          label: '$dateStr · $timeStr',
                          color: scheme.subtext,
                        ),
                        if (ticket.location != null &&
                            ticket.location!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _IconRow(
                            icon: Icons.location_on_outlined,
                            label: ticket.location!,
                            color: scheme.subtext,
                          ),
                        ],
                        const SizedBox(height: 6),
                        // Meta: "GROUP · HOST ALEX" or "PERSONAL"
                        Text(
                          metaLine,
                          style: TextStyle(
                            fontFamily: 'BricolageGrotesque',
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                            color: scheme.meta,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ── Action buttons ─────────────────────────────────────────────
              if (actions.cancelEnabled ||
                  actions.finishVisible ||
                  actions.reviewVisible ||
                  showSeeReview ||
                  actions.acceptDeclineVisible) ...[
                const SizedBox(height: 12),
                _buildButtons(actions, scheme, showSeeReview: showSeeReview),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFinishedRating(int rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.star_rounded,
          size: 16,
          color: AppColors.butter,
        ),
        const SizedBox(width: 4),
        Text(
          '$rating/10',
          style: const TextStyle(
            fontFamily: 'Bricolage Grotesque',
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.butter,
          ),
        ),
      ],
    );
  }

  Widget _buildPoster() {
    final url = ticket.posterUrl();
    if (url == null) {
      return Container(
        width: 60,
        height: 88,
        decoration: BoxDecoration(
          color: AppColors.line,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.movie, color: AppColors.muted),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      width: 60,
      height: 88,
      fit: BoxFit.cover,
      errorWidget: (_, __, ___) => Container(
        width: 60,
        height: 88,
        color: AppColors.line,
        child: const Icon(Icons.movie, color: AppColors.muted),
      ),
    );
  }

  Widget _buildButtons(
    TicketActions actions,
    _CardScheme scheme, {
    required bool showSeeReview,
  }) {
    final isFinished = ticket.status == 'finished';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Cancel
            if (actions.cancelEnabled) ...[
              _OutlineButton(
                label: 'Cancel',
                onTap: onCancel,
                borderColor: AppColors.red,
                textColor: AppColors.red,
              ),
              const SizedBox(width: 8),
            ],
            // Finish (enabled or disabled)
            if (actions.finishVisible) ...[
              isFinishLoading
                  ? _FilledButton(
                      label: '',
                      loading: true,
                      onTap: null,
                      bgColor: AppColors.red,
                      textColor: Colors.white,
                    )
                  : _FilledButton(
                      label: 'Finish',
                      onTap: actions.finishEnabled ? onFinish : null,
                      bgColor: actions.finishEnabled
                          ? AppColors.red
                          : AppColors.line,
                      textColor: actions.finishEnabled
                          ? Colors.white
                          : AppColors.muted,
                    ),
            ],
            // Review (when finished & not reviewed yet)
            if (actions.reviewVisible) ...[
              _FilledButton(
                label: 'Review',
                onTap: onReview,
                bgColor: isFinished ? AppColors.red : AppColors.red,
                textColor: Colors.white,
              ),
            ],
            // See review (when finished & already reviewed in Journal, 06q)
            if (showSeeReview) ...[
              _FilledButton(
                label: 'See review',
                onTap: onSeeReview,
                bgColor: Colors.white,
                textColor: AppColors.red,
              ),
              if (ticket.userRating != null) ...[
                const SizedBox(width: 10),
                _buildFinishedRating(ticket.userRating!),
              ],
            ],
            // Accept / Decline (Ticket Box context only)
            if (actions.acceptDeclineVisible) ...[
              _OutlineButton(
                label: 'Decline',
                onTap: onDecline,
                borderColor: AppColors.red,
                textColor: AppColors.red,
              ),
              const SizedBox(width: 8),
              _FilledButton(
                label: 'Accept',
                onTap: onAccept,
                bgColor: AppColors.green,
                textColor: Colors.white,
              ),
            ],
          ],
        ),
        // "Tersedia mulai jam tayang" hint
        if (actions.finishHintVisible) ...[
          const SizedBox(height: 4),
          Text(
            'Available at showtime',
            style: TextStyle(
              fontFamily: 'BricolageGrotesque',
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: scheme.subtext,
            ),
          ),
        ],
      ],
    );
  }

  String _buildMetaLine() {
    if (ticket.planType == 'solo') {
      return 'WATCHED BEFORE';
    }
    final type = ticket.planType.toUpperCase();
    if (ticket.planType == 'personal') return type;
    if (ticket.role == 'host') {
      return '$type · HOST (YOU)';
    }
    final hostName = ticket.hostUsername?.trim();
    if (hostName != null && hostName.isNotEmpty) {
      return '$type · HOST ${hostName.toUpperCase()}';
    }
    return '$type · HOST';
  }

  String _formatCardDate(DateTime local) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final wd = weekdays[local.weekday - 1];
    final mo = months[local.month - 1];
    return '$wd, $mo ${local.day}';
  }

  String _formatCardTime(DateTime local) {
    final h = local.hour > 12
        ? local.hour - 12
        : (local.hour == 0 ? 12 : local.hour);
    final m = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }
}

// ─── Colour scheme helper ──────────────────────────────────────────────────────

class _CardScheme {
  const _CardScheme({
    required this.fill,
    required this.border,
    required this.text,
    required this.subtext,
    required this.meta,
  });
  final Color fill;
  final Color border;
  final Color text;
  final Color subtext;
  final Color meta;
}

// ─── Small button helpers ──────────────────────────────────────────────────────

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({
    required this.label,
    required this.onTap,
    required this.borderColor,
    required this.textColor,
  });
  final String label;
  final VoidCallback? onTap;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: borderColor, width: 1.5),
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'BricolageGrotesque',
            fontWeight: FontWeight.w700,
            fontSize: 13,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

class _FilledButton extends StatelessWidget {
  const _FilledButton({
    required this.label,
    required this.onTap,
    required this.bgColor,
    required this.textColor,
    this.loading = false,
  });
  final String label;
  final VoidCallback? onTap;
  final Color bgColor;
  final Color textColor;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(15),
        ),
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontFamily: 'BricolageGrotesque',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: textColor,
                ),
              ),
      ),
    );
  }
}

// ─── Icon + label row ─────────────────────────────────────────────────────────

class _IconRow extends StatelessWidget {
  const _IconRow({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'BricolageGrotesque',
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
