import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/pop_pass_data.dart';
import '../../../providers/ticket_provider.dart';
import '../../widgets/error_retry.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/state_badge.dart';

/// Screen 10 Pop Pass (Frames 10a - 10i).
///
/// Shows admission ticket with:
/// - Movie poster & status badge.
/// - Admission tag ('ADMIT · MATES' or 'ADMIT · ONE').
/// - Movie title, showtime, location.
/// - Mates list with avatars and statuses.
/// - Barcode & unique ticket code (FR-29, UC18: POP-XXXX-HOST).
/// - Bottom contextual actions:
///   - Pending (10a, 10b, 10c): Accept and Decline buttons.
///   - Accepted (10d, 10h): "Cancel dan Finish dilakukan di Pop Schedule" note.
///   - Final (Declined 10e, Canceled 10f, Finished 10g): "Status ini final dan tidak dapat diubah" note.
/// - Loading skeleton (10i).
class PopPassScreen extends StatefulWidget {
  const PopPassScreen({super.key, required this.planId});

  final String planId;

  @override
  State<PopPassScreen> createState() => _PopPassScreenState();
}

class _PopPassScreenState extends State<PopPassScreen> {
  PopPassData? _data;
  bool _isLoading = true;
  String? _error;

  bool _isAccepting = false;
  bool _isDeclining = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final provider = context.read<TicketProvider>();
      final details = await provider.getPopPassDetails(widget.planId);
      if (!mounted) return;

      if (details == null) {
        setState(() {
          _error = 'Plan tidak ditemukan atau Anda tidak memiliki akses.';
          _isLoading = false;
        });
      } else {
        setState(() {
          _data = details;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat Pop Pass. Silakan coba lagi.';
        _isLoading = false;
      });
    }
  }

  Future<void> _respond(bool accept) async {
    setState(() {
      if (accept) {
        _isAccepting = true;
      } else {
        _isDeclining = true;
      }
    });

    try {
      final provider = context.read<TicketProvider>();
      final result = await provider.respondInvite(widget.planId, accept);

      if (!mounted) return;

      if (result.isOk) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept
                  ? 'Undangan berhasil diterima!'
                  : 'Undangan berhasil ditolak.',
            ),
            backgroundColor: accept ? AppColors.green : AppColors.ink,
          ),
        );
        await _loadDetails();
      } else {
        final errMsg = result is Err<void>
            ? result.message
            : 'Gagal memproses undangan.';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errMsg),
            backgroundColor: AppColors.brightRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAccepting = false;
          _isDeclining = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.line),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => Navigator.of(context).maybePop(),
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.chevron_left,
                    color: AppColors.ink,
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
          const Text(
            'Pop Pass',
            style: TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildSkeleton();
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ErrorRetry(
            message: _error!,
            onRetry: _loadDetails,
          ),
        ),
      );
    }

    final data = _data!;
    final isCanceled = data.myStatus == 'canceled';
    final cardBg = isCanceled ? const Color(0xFFEFEBE7) : Colors.white;
    final cardBorder = isCanceled ? const Color(0xFFCFC8C2) : AppColors.line;
    final barcodeColor = (isCanceled || data.myStatus == 'declined')
        ? const Color(0xFFB8B1AB)
        : AppColors.ink;

    return RefreshIndicator(
      onRefresh: _loadDetails,
      color: AppColors.red,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          children: [
            // ── The Ticket Card ─────────────────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: cardBorder, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 16,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Poster & status badge
                  _buildPosterArea(data),

                  // 2. Notched Perforation line
                  _buildPerforation(cardBg, cardBorder),

                  // 3. Ticket body
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tag: ADMIT · MATES or ADMIT · ONE
                        Text(
                          data.isGroup ? 'ADMIT · MATES' : 'ADMIT · ONE',
                          style: const TextStyle(
                            fontFamily: 'Bricolage Grotesque',
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.red,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Title
                        Text(
                          data.movieTitle,
                          style: const TextStyle(
                            fontFamily: 'Bricolage Grotesque',
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Showtime
                        Text(
                          DateFormat('EEE, MMM d · h:mm a')
                              .format(data.startAt.toLocal()),
                          style: const TextStyle(
                            fontFamily: 'Bricolage Grotesque',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 6),

                        // Location
                        if (data.location != null &&
                            data.location!.trim().isNotEmpty) ...[
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 16,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  data.location!,
                                  style: const TextStyle(
                                    fontFamily: 'Bricolage Grotesque',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],

                        const SizedBox(height: 8),

                        // 4. Mates section
                        _buildMatesSection(data),

                        const SizedBox(height: 20),

                        // 5. Barcode graphics
                        _BarcodeWidget(color: barcodeColor),
                        const SizedBox(height: 10),

                        // 6. Ticket Code text (e.g. POP-0421-ALEX)
                        Center(
                          child: Text(
                            data.ticketCode,
                            style: const TextStyle(
                              fontFamily: 'Bricolage Grotesque',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Contextual Bottom Note or Action Buttons ────────────────────
            _buildBottomSection(data),
          ],
        ),
      ),
    );
  }

  Widget _buildPosterArea(PopPassData data) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: Stack(
        children: [
          SizedBox(
            height: 200,
            width: double.infinity,
            child: data.posterUrl() != null
                ? CachedNetworkImage(
                    imageUrl: data.posterUrl()!,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      color: AppColors.warmGray,
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.red,
                        ),
                      ),
                    ),
                    errorWidget: (_, __, ___) => Container(
                      color: AppColors.line,
                      child: const Icon(Icons.movie, size: 48, color: AppColors.muted),
                    ),
                  )
                : Container(
                    color: AppColors.line,
                    child: const Icon(Icons.movie, size: 48, color: AppColors.muted),
                  ),
          ),
          Positioned(
            top: 14,
            right: 14,
            child: StateBadge(status: StateBadge.fromString(data.myStatus)),
          ),
        ],
      ),
    );
  }

  Widget _buildPerforation(Color cardBg, Color cardBorder) {
    return SizedBox(
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Dashed line
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const dashWidth = 6.0;
                const dashSpace = 4.0;
                final count = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(count, (_) {
                    return const SizedBox(
                      width: dashWidth,
                      height: 1.5,
                      child: DecoratedBox(
                        decoration: BoxDecoration(color: AppColors.line),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          // Left cutout notch
          Positioned(
            left: -12,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.background,
                shape: BoxShape.circle,
                border: Border.all(color: cardBorder, width: 1.5),
              ),
            ),
          ),
          // Right cutout notch
          Positioned(
            right: -12,
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: AppColors.background,
                shape: BoxShape.circle,
                border: Border.all(color: cardBorder, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatesSection(PopPassData data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MATES',
          style: TextStyle(
            fontFamily: 'Bricolage Grotesque',
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.muted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: data.isPersonal
                ? [
                    _buildMateItem(
                      username: 'You',
                      subtext: 'Host',
                      isHost: true,
                      initial: 'Y',
                    ),
                  ]
                : data.mates.map((mate) {
                    final subtext = mate.isHost
                        ? 'Host'
                        : _capitalize(mate.status);
                    final subColor = mate.isHost
                        ? AppColors.muted
                        : _mateStatusColor(mate.status);
                    return Padding(
                      padding: const EdgeInsets.only(right: 20),
                      child: _buildMateItem(
                        username: mate.isMe ? 'You' : mate.username,
                        subtext: subtext,
                        subColor: subColor,
                        isHost: mate.isHost,
                        initial: (mate.isMe
                                ? 'You'
                                : mate.username)
                            .characters
                            .first
                            .toUpperCase(),
                      ),
                    );
                  }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildMateItem({
    required String username,
    required String subtext,
    Color subColor = AppColors.muted,
    required bool isHost,
    required String initial,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: 16,
          backgroundColor: isHost ? AppColors.red : AppColors.cream,
          child: Text(
            initial,
            style: TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isHost ? Colors.white : AppColors.red,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              username,
              style: const TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            Text(
              subtext,
              style: TextStyle(
                fontFamily: 'Bricolage Grotesque',
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: subColor,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _mateStatusColor(String status) {
    switch (status) {
      case 'accepted':
        return AppColors.green;
      case 'pending':
        return const Color(0xFFA66008);
      case 'declined':
        return AppColors.red;
      case 'canceled':
        return AppColors.muted;
      default:
        return AppColors.muted;
    }
  }

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  Widget _buildBottomSection(PopPassData data) {
    if (data.isPending) {
      // Frames 10a, 10b, 10c
      return Row(
        children: [
          Expanded(
            child: PillButton(
              label: 'Accept',
              isLoading: _isAccepting,
              onPressed: (_isAccepting || _isDeclining)
                  ? null
                  : () => _respond(true),
              color: AppColors.red,
              height: 48,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: PillButton(
              label: 'Decline',
              isOutlined: true,
              isLoading: _isDeclining,
              onPressed: (_isAccepting || _isDeclining)
                  ? null
                  : () => _respond(false),
              color: AppColors.red,
              height: 48,
              fontSize: 14,
            ),
          ),
        ],
      );
    }

    if (data.isAccepted) {
      // Frames 10d, 10h
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Cancel dan Finish dilakukan di Pop Schedule',
            style: TextStyle(
              fontFamily: 'Bricolage Grotesque',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),
        ),
      );
    }

    // Frames 10e, 10f, 10g (Declined, Canceled, Finished)
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          'Status ini final dan tidak dapat diubah',
          style: TextStyle(
            fontFamily: 'Bricolage Grotesque',
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.muted,
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: Column(
          children: [
            Container(
              height: 580,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.line, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    height: 200,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFE9E3),
                      borderRadius:
                          BorderRadius.vertical(top: Radius.circular(26)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 90,
                          height: 10,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE9E3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: 200,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE9E3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: 150,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE9E3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: 130,
                          height: 12,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE9E3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          width: 270,
                          height: 56,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFE9E3),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarcodeWidget extends StatelessWidget {
  const _BarcodeWidget({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final barPattern = [
      3, 6, 3, 4, 2, 6, 5, 4, 2, 6, 3, 4, 2, 3, 5, 6, 3, 4, 5, 3, 5, 3, 2, 3, 2,
      4, 5, 3, 3, 5, 3, 4, 5, 4, 3, 6, 2, 3, 3, 5, 3, 3, 3, 5, 2, 5, 2, 3, 5, 3,
      3, 3, 3, 6, 2, 3, 2, 4, 2, 3, 3, 6, 3, 6, 2, 4, 3, 5, 2, 5, 3, 3, 3, 3, 2,
      4, 2, 3, 2, 5, 3
    ];

    return SizedBox(
      height: 56,
      child: Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(barPattern.length, (i) {
              final isBar = i % 2 == 0;
              final width = barPattern[i].toDouble();
              if (isBar) {
                return Container(
                  width: width,
                  height: 56,
                  color: color,
                );
              } else {
                return SizedBox(width: width);
              }
            }),
          ),
        ),
      ),
    );
  }
}
