import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/widgets/common_widgets.dart';
import 'package:automate/features/authentication/viewmodel/auth_view_model.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isResending = false;
  int _cooldownSeconds = 60;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _startCooldown();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_cooldownSeconds > 1) {
          _cooldownSeconds--;
        } else {
          _cooldownSeconds = 0;
          timer.cancel();
        }
      });
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    String email = 'arjun.kumar@example.com';
    if (args is Map<String, dynamic> && args['email'] != null) {
      email = args['email'];
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: SafeArea(
        child: Column(
          children: [
            const AppHeader(title: 'Check your inbox', showBack: true),
            const SizedBox(height: 24),
            const Text(
              'Check your inbox',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Verification email sent',
              style: TextStyle(fontSize: 16, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: Column(
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1E),
                      borderRadius: BorderRadius.circular(32),
                    ),
                    child: const Center(
                      child: Icon(Icons.email, color: Colors.white, size: 48),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'We sent a verification link to',
                    style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    email,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  PrimaryButton(
                    text: "I've verified",
                    onPressed: () async {
                      debugPrint(
                        '[AuthFlow] Email verification check button pressed.',
                      );
                      final authViewModel = Provider.of<AuthViewModel>(
                        context,
                        listen: false,
                      );
                      setState(() => _isResending = true);
                      try {
                        final isVerified = await authViewModel
                            .checkEmailVerification();
                        debugPrint(
                          '[AuthFlow] Email verification status after reload(): isVerified = $isVerified',
                        );
                        if (!mounted) return;
                        setState(() => _isResending = false);
                        if (isVerified) {
                          debugPrint(
                            '[AuthFlow] Email verified. Navigating to RoleSelectionScreen.',
                          );
                          Navigator.pushNamed(
                            context,
                            AppConstants.roleSelection,
                          );
                        } else {
                          debugPrint('[AuthFlow] Email not verified yet.');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Email not verified yet. Please check your inbox and click the verification link.',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        debugPrint(
                          '[AuthFlow] Email verification check failed: $e',
                        );
                        if (!mounted) return;
                        setState(() => _isResending = false);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Verification check failed: ${e.toString()}',
                            ),
                          ),
                        );
                      }
                    },
                    isLoading: _isResending,
                  ),
                  const SizedBox(height: 16),
                  SecondaryButton(
                    text: _cooldownSeconds > 0
                        ? 'Resend email (${_cooldownSeconds}s)'
                        : 'Resend email',
                    onPressed: _cooldownSeconds > 0
                        ? () {}
                        : () async {
                            debugPrint('[AuthFlow] Resend verification email button pressed.');
                            final authViewModel = Provider.of<AuthViewModel>(
                              context,
                              listen: false,
                            );
                            setState(() => _isResending = true);
                            try {
                              await authViewModel.sendEmailVerification();
                              if (!mounted) return;
                              setState(() => _isResending = false);
                              debugPrint('[AuthFlow] Verification email resent successfully.');
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Verification email resent successfully',
                                  ),
                                ),
                              );
                              _startCooldown();
                            } catch (e) {
                              debugPrint('[AuthFlow] Failed to resend email: $e');
                              if (!mounted) return;
                              setState(() => _isResending = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Failed to resend email: ${e.toString()}',
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Didn't get it? Check your spam folder.",
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
