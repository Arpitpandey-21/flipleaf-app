import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:emanga_app/core/app_theme.dart';
import 'package:emanga_app/core/brand_mark.dart';
import 'package:emanga_app/services/api_client.dart';
import 'package:emanga_app/services/session_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    this.initialRegisterMode = false,
  });

  final bool initialRegisterMode;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final SessionController _session = SessionController.instance;

  late bool _isRegisterMode;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  String? _inlineError;
  String _passwordDraft = '';

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegisterMode;
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _switchMode(bool registerMode) {
    if (_isSubmitting || _isRegisterMode == registerMode) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isRegisterMode = registerMode;
      _inlineError = null;
    });
  }

  void _onAuthCompleted() {
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _submitAuth() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();

    setState(() {
      _isSubmitting = true;
      _inlineError = null;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final username = _usernameController.text.trim();

    try {
      if (_isRegisterMode) {
        await _session.register(
          username: username,
          email: email,
          password: password,
        );
        if (!mounted) return;
        setState(() => _isSubmitting = false);
        await _openOtpBottomSheet(email: email, fallbackUsername: username);
      } else {
        await _session.login(email: email, password: password);
        if (!mounted) return;
        _onAuthCompleted();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _inlineError = ApiClient.formatError(e);
      });
    }
  }

  Future<void> _openOtpBottomSheet({
    required String email,
    required String fallbackUsername,
  }) async {
    final verified = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return _OtpVerificationSheet(
          email: email,
          fallbackUsername: fallbackUsername,
          session: _session,
          onVerified: () => Navigator.of(sheetContext).pop(true),
          onCancel: () => Navigator.of(sheetContext).pop(false),
        );
      },
    );

    if (verified == true && mounted) {
      _onAuthCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Clean AppBar Row
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 20, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed:
                        _isSubmitting ? null : () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary,
                      size: 20,
                    ),
                    tooltip: 'Back',
                  ),
                  const Spacer(),
                  const FlipLeafBrand(fontSize: 19, emblemSize: 24),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Animated Title & Subtitle
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOut,
                      child: Align(
                        key: ValueKey(_isRegisterMode),
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isRegisterMode
                                  ? 'Create your account'
                                  : 'Welcome back',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isRegisterMode
                                  ? 'Choose a handle and verify your email to sync your shelf across devices.'
                                  : 'Sign in to resume chapters and sync your saved series.',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14.5,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Underlined Mode Switcher
                    Container(
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: AppColors.border, width: 1),
                        ),
                      ),
                      child: Row(
                        children: [
                          _UnderlineTab(
                            label: 'Sign in',
                            active: !_isRegisterMode,
                            onTap: () => _switchMode(false),
                          ),
                          const SizedBox(width: 28),
                          _UnderlineTab(
                            label: 'Create account',
                            active: _isRegisterMode,
                            onTap: () => _switchMode(true),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    if (_inlineError != null) ...[
                      _ErrorCallout(
                        message: _inlineError!,
                        onDismiss: () => setState(() => _inlineError = null),
                      ),
                      const SizedBox(height: 20),
                    ],

                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            child: _isRegisterMode
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const _FieldLabel('Handle'),
                                      const SizedBox(height: 8),
                                      TextFormField(
                                        controller: _usernameController,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 15,
                                        ),
                                        textInputAction: TextInputAction.next,
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'[a-zA-Z0-9_]'),
                                          ),
                                          LengthLimitingTextInputFormatter(20),
                                        ],
                                        decoration: _inputDecoration(
                                          hint: 'your_handle',
                                          icon: Icons.alternate_email_rounded,
                                        ),
                                        validator: (val) {
                                          if (!_isRegisterMode) return null;
                                          final v = val?.trim() ?? '';
                                          if (v.length < 3) {
                                            return 'Use 3–20 letters, numbers, or underscores';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        '3–20 characters • letters, numbers, underscores',
                                        style: TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),

                          const _FieldLabel('Email'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                            ),
                            decoration: _inputDecoration(
                              hint: 'you@example.com',
                              icon: Icons.mail_outline_rounded,
                            ),
                            validator: (val) {
                              final v = val?.trim() ?? '';
                              if (!_emailPattern.hasMatch(v)) {
                                return 'Enter a valid email address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          const _FieldLabel('Password'),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: _isRegisterMode
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            onChanged: (val) {
                              if (_isRegisterMode) {
                                setState(() => _passwordDraft = val);
                              }
                            },
                            onFieldSubmitted: (_) => _submitAuth(),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                            ),
                            decoration: _inputDecoration(
                              hint: _isRegisterMode
                                  ? 'At least 6 characters'
                                  : 'Enter your password',
                              icon: Icons.lock_outline_rounded,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: AppColors.textSecondary,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                              ),
                            ),
                            validator: (val) {
                              final pwd = val ?? '';
                              final minLen = _isRegisterMode ? 6 : 4;
                              if (pwd.length < minLen) {
                                return 'Password must be at least $minLen characters';
                              }
                              return null;
                            },
                          ),

                          if (_isRegisterMode && _passwordDraft.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _PasswordStrengthMeter(password: _passwordDraft),
                          ],

                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isSubmitting ? null : _submitAuth,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    AppColors.accent.withValues(alpha: 0.45),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Text(
                                      _isRegisterMode
                                          ? 'Send verification code'
                                          : 'Sign in',
                                      style: const TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: Text(
                              _isRegisterMode
                                  ? 'We will send a 6-digit verification code to confirm your email.'
                                  : 'By continuing, you agree to Flip·Leaf Terms and Reading Guidelines.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    );
  }
}

class _PasswordStrengthMeter extends StatelessWidget {
  const _PasswordStrengthMeter({required this.password});

  final String password;

  int get _score {
    var score = 0;
    if (password.length >= 6) score++;
    if (password.length >= 8 &&
        RegExp(r'[A-Za-z]').hasMatch(password) &&
        RegExp(r'\d').hasMatch(password)) {
      score++;
    }
    if (password.length >= 10 &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      score++;
    }
    return score.clamp(1, 3);
  }

  @override
  Widget build(BuildContext context) {
    final score = _score;
    final label = switch (score) {
      1 => 'Weak',
      2 => 'Fair',
      _ => 'Strong',
    };
    final activeColor = switch (score) {
      1 => AppColors.danger,
      2 => AppColors.warning,
      _ => AppColors.success,
    };

    return Row(
      children: [
        Expanded(
          child: Row(
            children: List.generate(3, (index) {
              final filled = index < score;
              return Expanded(
                child: Container(
                  height: 3.5,
                  margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: filled ? activeColor : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            color: activeColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _UnderlineTab extends StatelessWidget {
  const _UnderlineTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.only(bottom: 12, top: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? AppColors.accent : Colors.transparent,
              width: 2.2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? AppColors.textPrimary : AppColors.textSecondary,
            fontSize: 15,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _ErrorCallout extends StatelessWidget {
  const _ErrorCallout({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.textSecondary,
              size: 18,
            ),
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// RESPONSIVE 6-DIGIT EMAIL OTP VERIFICATION BOTTOM SHEET
// ============================================================================

class _OtpVerificationSheet extends StatefulWidget {
  const _OtpVerificationSheet({
    required this.email,
    required this.fallbackUsername,
    required this.session,
    required this.onVerified,
    required this.onCancel,
  });

  final String email;
  final String fallbackUsername;
  final SessionController session;
  final VoidCallback onVerified;
  final VoidCallback onCancel;

  @override
  State<_OtpVerificationSheet> createState() => _OtpVerificationSheetState();
}

class _OtpVerificationSheetState extends State<_OtpVerificationSheet> {
  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  Timer? _timer;
  int _secondsLeft = 60;
  bool _isVerifying = false;
  bool _isResending = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _startCountdown();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _otpCode => _controllers.map((c) => c.text).join();

  String get _formattedTimer {
    final mins = (_secondsLeft ~/ 60).toString();
    final secs = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _handleOtpInput(int index, String raw) {
    final digitsOnly = raw.replaceAll(RegExp(r'\D'), '');

    if (digitsOnly.length > 1) {
      for (var i = 0; i < 6; i++) {
        _controllers[i].text = i < digitsOnly.length ? digitsOnly[i] : '';
      }
      final nextIndex = digitsOnly.length >= 6 ? 5 : digitsOnly.length;
      _focusNodes[nextIndex].requestFocus();
      if (_errorText != null) setState(() => _errorText = null);
      if (digitsOnly.length >= 6) _verifyOtp();
      return;
    }

    if (digitsOnly != raw) {
      _controllers[index].text = digitsOnly;
      _controllers[index].selection = TextSelection.collapsed(
        offset: digitsOnly.length,
      );
    }

    if (_errorText != null) setState(() => _errorText = null);

    if (digitsOnly.isNotEmpty) {
      if (index < 5) {
        _focusNodes[index + 1].requestFocus();
      } else {
        _verifyOtp();
      }
    }
  }

  KeyEventResult _handleKeyEvent(int index, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.backspace &&
        _controllers[index].text.isEmpty &&
        index > 0) {
      _controllers[index - 1].clear();
      _focusNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _verifyOtp() async {
    final otp = _otpCode;
    if (otp.length != 6) {
      setState(() => _errorText = 'Enter all 6 digits from your email.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isVerifying = true;
      _errorText = null;
    });

    try {
      await widget.session.verifyOtp(
        email: widget.email,
        otp: otp,
        fallbackUsername: widget.fallbackUsername,
      );
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      widget.onVerified();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorText = ApiClient.formatError(e);
      });
    }
  }

  Future<void> _resendOtp() async {
    if (_secondsLeft > 0 || _isResending) return;
    setState(() {
      _isResending = true;
      _errorText = null;
    });

    try {
      await widget.session.resendOtp(widget.email);
      if (!mounted) return;
      setState(() => _isResending = false);
      _startCountdown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isResending = false;
        _errorText = ApiClient.formatError(e);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(22, 12, 22, bottomInset + 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Spacer(),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: _isVerifying ? null : widget.onCancel,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    tooltip: 'Close',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.accentMuted,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              color: AppColors.accent,
              size: 24,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Verify your email',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Text(
                widget.email,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              GestureDetector(
                onTap: _isVerifying ? null : widget.onCancel,
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          Row(
            children: List.generate(6, (index) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index < 5 ? 8 : 0),
                  child: SizedBox(
                    height: 54,
                    child: Focus(
                      onKeyEvent: (_, event) => _handleKeyEvent(index, event),
                      child: TextField(
                        controller: _controllers[index],
                        focusNode: _focusNodes[index],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                          filled: true,
                          fillColor: AppColors.background,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: _errorText != null
                                  ? AppColors.danger
                                  : AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.accent,
                              width: 1.8,
                            ),
                          ),
                        ),
                        onChanged: (val) => _handleOtpInput(index, val),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _isVerifying ? null : _verifyOtp,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isVerifying
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Verify & continue',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Didn’t receive a code? ',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              GestureDetector(
                onTap: _secondsLeft == 0 ? _resendOtp : null,
                child: Text(
                  _isResending
                      ? 'Sending...'
                      : _secondsLeft > 0
                          ? 'Resend in $_formattedTimer'
                          : 'Resend code',
                  style: TextStyle(
                    color: _secondsLeft > 0
                        ? AppColors.textMuted
                        : AppColors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
