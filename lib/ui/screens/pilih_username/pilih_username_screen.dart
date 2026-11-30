import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/auth_provider.dart';
import '../../widgets/pill_button.dart';

/// Screen 02 Pilih username (SRS v2.1 FR-02, FR-03, FR-39; UC02; Table 5).
///
/// Shown once after a user's first Google Sign-In when no row exists in `profiles`.
/// Cannot be bypassed with the system back button.
class PilihUsernameScreen extends StatefulWidget {
  const PilihUsernameScreen({super.key, this.autoPrepareSuggestion = true});

  final bool autoPrepareSuggestion;

  @override
  State<PilihUsernameScreen> createState() => _PilihUsernameScreenState();
}

class _PilihUsernameScreenState extends State<PilihUsernameScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    if (widget.autoPrepareSuggestion) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _initSuggestion());
    }
  }

  Future<void> _initSuggestion() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final suggestion = await auth.prepareInitialUsernameSuggestion();
    if (!mounted) return;
    if (_controller.text.isEmpty) {
      _controller.text = suggestion;
      _controller.selection = TextSelection.collapsed(offset: suggestion.length);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _onSave() async {
    final auth = context.read<AuthProvider>();
    final ok = await auth.submitUsername(_controller.text);
    if (!mounted) return;
    if (ok) {
      context.go(Routes.popping);
    }
  }

  void _applySuggestion(String username) {
    _controller.text = username;
    _controller.selection = TextSelection.collapsed(offset: username.length);
    context.read<AuthProvider>().onUsernameChanged(
          username,
          debounce: Duration.zero,
        );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final email = auth.currentUserEmail;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header badge
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.butter, width: 1.5),
                        ),
                        child: const Icon(
                          Icons.alternate_email_rounded,
                          color: AppColors.red,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    const Text(
                      'Choose username',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      email != null && email.isNotEmpty
                          ? 'Signed in as $email.\nMates use your username to tag you in plans.'
                          : 'Mates use your username to tag you in plans.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppColors.muted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // Pill username field (matching Register field style)
                    TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: !auth.isSavingUsername,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.done,
                      inputFormatters: [
                        FilteringTextInputFormatter.deny(RegExp(r'\s')),
                        _LowercaseTextFormatter(),
                        LengthLimitingTextInputFormatter(15),
                      ],
                      onChanged: (val) => auth.onUsernameChanged(val),
                      onSubmitted: (_) {
                        if (auth.canSaveUsername) _onSave();
                      },
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'username',
                        hintStyle: const TextStyle(
                          color: AppColors.muted,
                          fontWeight: FontWeight.w400,
                        ),
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.muted,
                          size: 20,
                        ),
                        suffixIcon: _buildAvailabilityIcon(auth.usernameCheckState),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: const BorderSide(color: AppColors.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(
                            color: _borderColorForState(auth.usernameCheckState),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(26),
                          borderSide: BorderSide(
                            color: auth.usernameCheckState ==
                                        UsernameCheckState.invalidFormat ||
                                    auth.usernameCheckState ==
                                        UsernameCheckState.taken
                                ? AppColors.brightRed
                                : AppColors.ink,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Availability status message
                    if (auth.usernameStatusMessage != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          auth.usernameStatusMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _statusColor(auth.usernameCheckState),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    // Rule hint below field
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'Rules: 3–15 characters, one word, lowercase letters and numbers only (a–z, 0–9). Cannot be changed later.',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w400,
                          color: AppColors.muted,
                          height: 1.35,
                        ),
                      ),
                    ),

                    // Save error & alternative suggestion
                    if (auth.saveUsernameError != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.brightRed.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              auth.saveUsernameError!,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.brightRed,
                              ),
                            ),
                            if (auth.suggestedAlternative != null) ...[
                              const SizedBox(height: 8),
                              ActionChip(
                                label: Text(
                                  'Use suggestion: ${auth.suggestedAlternative}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.ink,
                                  ),
                                ),
                                backgroundColor: AppColors.cream,
                                side: const BorderSide(color: AppColors.butter),
                                onPressed: () =>
                                    _applySuggestion(auth.suggestedAlternative!),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 28),

                    // Save CTA (disabled until valid AND available)
                    PillButton(
                      label: 'Save',
                      isLoading: auth.isSavingUsername,
                      onPressed: auth.canSaveUsername ? _onSave : null,
                      color: AppColors.red,
                      height: 52,
                      fontSize: 15,
                    ),

                    const SizedBox(height: 16),

                    // Allow switching Google account cleanly without bypassing profile
                    TextButton(
                      onPressed: auth.isSavingUsername
                          ? null
                          : () => context.read<AuthProvider>().signOut(),
                      child: const Text(
                        'Switch Google account',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget? _buildAvailabilityIcon(UsernameCheckState state) {
    switch (state) {
      case UsernameCheckState.checking:
        return const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.muted,
            ),
          ),
        );
      case UsernameCheckState.available:
        return const Icon(
          Icons.check_circle_rounded,
          color: AppColors.green,
          size: 22,
        );
      case UsernameCheckState.taken:
      case UsernameCheckState.invalidFormat:
      case UsernameCheckState.error:
        return const Icon(
          Icons.error_rounded,
          color: AppColors.brightRed,
          size: 22,
        );
      case UsernameCheckState.idle:
        return null;
    }
  }

  Color _borderColorForState(UsernameCheckState state) {
    switch (state) {
      case UsernameCheckState.available:
        return AppColors.green;
      case UsernameCheckState.taken:
      case UsernameCheckState.invalidFormat:
      case UsernameCheckState.error:
        return AppColors.brightRed;
      case UsernameCheckState.idle:
      case UsernameCheckState.checking:
        return AppColors.line;
    }
  }

  Color _statusColor(UsernameCheckState state) {
    switch (state) {
      case UsernameCheckState.available:
        return AppColors.green;
      case UsernameCheckState.taken:
      case UsernameCheckState.invalidFormat:
      case UsernameCheckState.error:
        return AppColors.brightRed;
      case UsernameCheckState.checking:
      case UsernameCheckState.idle:
        return AppColors.muted;
    }
  }
}

class _LowercaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(
      text: newValue.text.toLowerCase(),
    );
  }
}
