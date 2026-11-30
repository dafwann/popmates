import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/date_utils.dart';
import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/movie.dart';
import '../../../providers/create_plan_provider.dart';
import '../../widgets/movie_search_picker.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/pill_field.dart';

class CreatePlanScreen extends StatefulWidget {
  const CreatePlanScreen({super.key, this.initialMovie});

  final Movie? initialMovie;

  @override
  State<CreatePlanScreen> createState() => _CreatePlanScreenState();
}

class _CreatePlanScreenState extends State<CreatePlanScreen> {
  late final TextEditingController _locationController;
  late final TextEditingController _noteController;
  late final TextEditingController _mateController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<CreatePlanProvider>();
    provider.init(initialMovie: widget.initialMovie);

    _locationController = TextEditingController(text: provider.location);
    _noteController = TextEditingController(text: provider.note);
    _mateController = TextEditingController(text: provider.mateQuery);
  }

  @override
  void dispose() {
    _locationController.dispose();
    _noteController.dispose();
    _mateController.dispose();
    super.dispose();
  }

  Future<void> _pickMovie() async {
    final movie = await MovieSearchPicker.showModal(
      context,
      title: 'Choose a movie',
    );
    if (movie != null && mounted) {
      context.read<CreatePlanProvider>().setMovie(movie);
    }
  }

  Future<void> _pickDate() async {
    final provider = context.read<CreatePlanProvider>();
    final now = DateTime.now();
    final initial = provider.selectedDate ?? now;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365 * 2)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.red,
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      provider.setDate(picked);
    }
  }

  Future<void> _pickTime() async {
    final provider = context.read<CreatePlanProvider>();
    final initial = provider.selectedTime ?? TimeOfDay.now();

    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.red,
              onPrimary: Colors.white,
              onSurface: AppColors.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      provider.setTime(picked);
    }
  }

  Future<void> _onSavePlan() async {
    final provider = context.read<CreatePlanProvider>();
    final success = await provider.savePlan();
    if (success && mounted) {
      context.go(Routes.schedule, extra: 'Plan saved');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CreatePlanProvider>(
      builder: (context, provider, _) {
        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        // 1. MOVIE
                        _buildSectionLabel('MOVIE'),
                        const SizedBox(height: 8),
                        _buildMovieSelector(provider),
                        const SizedBox(height: 16),

                        // 2. TYPE
                        _buildSectionLabel('TYPE'),
                        const SizedBox(height: 8),
                        _buildTypeSegmented(provider),
                        const SizedBox(height: 16),

                        // 3. DATE & TIME
                        _buildDateTimeRow(provider),
                        const SizedBox(height: 16),

                        // 4. LOCATION
                        _buildSectionLabel('LOCATION'),
                        const SizedBox(height: 8),
                        PillField(
                          controller: _locationController,
                          hint: 'Cinema or home',
                          prefixIcon: const Icon(
                            Icons.location_on_outlined,
                            color: AppColors.red,
                            size: 20,
                          ),
                          onChanged: provider.setLocation,
                        ),
                        const SizedBox(height: 16),

                        // 5. TAG MATES (Group only)
                        if (provider.isGroup) ...[
                          _buildSectionLabel('TAG MATES (USERNAME)'),
                          const SizedBox(height: 8),
                          _buildTagMatesSection(provider),
                          const SizedBox(height: 16),
                        ],

                        // 6. NOTE (optional)
                        _buildSectionLabel('NOTE (OPTIONAL)'),
                        const SizedBox(height: 8),
                        PillField(
                          controller: _noteController,
                          hint: 'Note (optional)',
                          onChanged: provider.setNote,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                _buildBottomBar(provider),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'NEW PLAN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                  color: AppColors.muted,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppColors.ink),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(Routes.schedule);
                  }
                },
              ),
            ],
          ),
          const Text(
            'Plan Movie Time',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: AppColors.muted,
      ),
    );
  }

  Widget _buildMovieSelector(CreatePlanProvider provider) {
    final movie = provider.movie;
    final hasMovie = movie != null;

    return InkWell(
      onTap: _pickMovie,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.warmGray,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasMovie ? movie.title : 'Choose a movie',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: hasMovie ? FontWeight.w700 : FontWeight.w500,
                  color: hasMovie ? AppColors.ink : AppColors.muted,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.muted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSegmented(CreatePlanProvider provider) {
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.warmGray,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildSegmentButton(
              title: 'Group',
              isSelected: provider.isGroup,
              onTap: () => provider.setPlanType('group'),
            ),
          ),
          Expanded(
            child: _buildSegmentButton(
              title: 'Personal',
              isSelected: provider.isPersonal,
              onTap: () => provider.setPlanType('personal'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentButton({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.red : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.muted,
          ),
        ),
      ),
    );
  }

  Widget _buildDateTimeRow(CreatePlanProvider provider) {
    final date = provider.selectedDate;
    final time = provider.selectedTime;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _buildSectionLabel('DATE')),
            const SizedBox(width: 12),
            Expanded(child: _buildSectionLabel('TIME')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.warmGray,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: AppColors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          date != null
                              ? AppDateUtils.formatDisplayDate(date)
                              : 'Pick date',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: date != null
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: date != null
                                ? AppColors.ink
                                : AppColors.muted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: AppColors.warmGray,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.access_time_outlined,
                        color: AppColors.red,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          time != null
                              ? AppDateUtils.formatDisplayTime(
                                  time.hour,
                                  time.minute,
                                )
                              : 'Pick time',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: time != null
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: time != null
                                ? AppColors.ink
                                : AppColors.muted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        if (provider.isPastDateTime) ...[
          const SizedBox(height: 8),
          const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.red,
                size: 16,
              ),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Date and time cannot be in the past',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTagMatesSection(CreatePlanProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillField(
          controller: _mateController,
          hint: 'Type exact username',
          inputFormatters: [
            FilteringTextInputFormatter.deny(RegExp(r'\s')),
          ],
          prefixIcon: const Icon(
            Icons.person_outline,
            color: AppColors.red,
            size: 20,
          ),
          onChanged: provider.onMateQueryChanged,
        ),
        const SizedBox(height: 8),

        // Error message (08l, 08m, 08n)
        if (provider.mateError != null)
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.red,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  provider.mateError!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.red,
                  ),
                ),
              ),
            ],
          )
        // Search result tile (08j)
        else if (provider.searchResult != null)
          _buildSearchResultTile(provider)
        // Default helper text (08a, 08h)
        else if (provider.taggedMates.isEmpty && provider.mateQuery.isEmpty)
          const Text(
            'Min. 1 mate. Type exact username, then tap the result.',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
          ),

        // Tagged mates chips (08k)
        if (provider.taggedMates.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: provider.taggedMates.map((mate) {
              return Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      mate.username,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => provider.removeMate(mate.id),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildSearchResultTile(CreatePlanProvider provider) {
    final mate = provider.searchResult!;
    final initial = mate.username.isNotEmpty
        ? mate.username[0].toUpperCase()
        : '?';

    return InkWell(
      onTap: () {
        provider.addSearchResultMate();
        _mateController.clear();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4F4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.red, width: 1.5),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 13,
              backgroundColor: AppColors.red,
              child: Text(
                initial,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                mate.username,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            const Text(
              'Tap to add',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar(CreatePlanProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: AppColors.line, width: 1),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Error Toast / Banner (08q)
          if (provider.saveError != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.red,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      provider.saveError!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],

          PillButton(
            label: 'Save plan',
            isLoading: provider.isSaving,
            color: provider.isFormValid ? AppColors.red : const Color(0xFFE3DCD6),
            textColor: provider.isFormValid ? Colors.white : const Color(0xFFA9A29D),
            onPressed: provider.isFormValid ? _onSavePlan : null,
          ),
          const SizedBox(height: 8),
          Text(
            provider.isGroup
                ? 'Mates get a Pop Pass in their Ticket Box'
                : 'Personal plans are automatically accepted',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
