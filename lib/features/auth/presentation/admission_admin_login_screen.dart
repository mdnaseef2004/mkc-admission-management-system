import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/mkc_backdrop.dart';
import '../../../../core/widgets/mkc_logo.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/role_badge.dart';
import '../../../../core/widgets/soft_card.dart';
import 'widgets/forgot_password_sheet.dart';

class AdmissionAdminLoginScreen extends ConsumerStatefulWidget {
  const AdmissionAdminLoginScreen({super.key});

  @override
  ConsumerState<AdmissionAdminLoginScreen> createState() =>
      _AdmissionAdminLoginScreenState();
}

class _AdmissionAdminLoginScreenState
    extends ConsumerState<AdmissionAdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController(
    text: MkcSupabaseService.isEnabled ? '' : 'admissions@mkc.edu',
  );
  final _passwordCtrl = TextEditingController(
    text: MkcSupabaseService.isEnabled ? '' : 'MKC@2026',
  );
  bool _rememberMe = true;
  bool _loading = false;
  String? _errorText;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _errorText = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _loading = true);
    if (!MkcSupabaseService.isEnabled) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
    }

    final err = await ref.read(authSessionProvider.notifier).authenticate(
          role: AdminRole.admissionAdmin,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          rememberMe: _rememberMe,
        );

    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      setState(() => _errorText = err);
      return;
    }
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      body: MkcBackdrop(
        accentColor: AppColors.admissionYellow,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton.filledTonal(
                        onPressed: () => context.go('/portal'),
                        style: IconButton.styleFrom(
                          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
                        ),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                        tooltip: 'Back to Portal Selector',
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Center(child: MkcLogo(lockup: true, crestSize: 72)),
                    const SizedBox(height: 16),
                    const Center(child: RoleBadge(role: AdminRole.admissionAdmin)),
                    const SizedBox(height: 18),
                    SoftCard(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Admission Admin Sign In',
                              style: AppTypography.bold(size: 20, color: primaryText),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Sign in with credentials issued by Super Admin.',
                              style: AppTypography.regular(size: 13, color: secondaryText),
                            ),
                            if (_errorText != null) ...[
                              const SizedBox(height: 14),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.statusDeniedSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _errorText!,
                                  style: AppTypography.medium(
                                    size: 12.5,
                                    color: AppColors.statusDenied,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            AppTextField(
                              label: 'Email Address',
                              hint: 'admissions@mkc.edu',
                              controller: _emailCtrl,
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Email is required';
                                }
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              label: 'Password',
                              hint: 'Enter your password',
                              controller: _passwordCtrl,
                              prefixIcon: Icons.lock_outline_rounded,
                              isPassword: true,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _submit(),
                              validator: (v) {
                                if (v == null || v.trim().length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              runSpacing: 4,
                              spacing: 8,
                              children: [
                                InkWell(
                                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Checkbox(
                                        value: _rememberMe,
                                        onChanged: (v) => setState(() => _rememberMe = v ?? false),
                                        activeColor: AppColors.royalBlue,
                                        visualDensity: VisualDensity.compact,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      Text(
                                        'Remember me',
                                        style: AppTypography.medium(size: 12.5, color: secondaryText),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => showForgotPasswordSheet(
                                    context,
                                    initialEmail: _emailCtrl.text,
                                    roleLabel: 'Admission Admin',
                                    accentColor: AppColors.admissionYellowDark,
                                  ),
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Forgot password?',
                                    style: AppTypography.semiBold(
                                      size: 12.5,
                                      color: AppColors.royalBlue,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            PrimaryButton(
                              label: 'Login',
                              loading: _loading,
                              icon: Icons.arrow_forward_rounded,
                              onPressed: _submit,
                            ),
                          ],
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
}
