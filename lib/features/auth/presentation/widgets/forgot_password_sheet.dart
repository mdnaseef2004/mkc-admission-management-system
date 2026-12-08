import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';

/// Builds a `mailto:` URI addressed to [kSuperAdminResetEmail] for password reset requests.
Uri buildSuperAdminResetMailtoUri({
  required String requesterEmail,
  required String roleLabel,
}) {
  final cleanEmail = requesterEmail.trim();
  final subject = 'MKC Admission Password Reset Request ($roleLabel)';
  final body =
      'Hello Super Admin,\n\n'
      'Please reset the password for the following MKC Admission portal account:\n'
      '- Portal Role: $roleLabel\n'
      '- Account Email: $cleanEmail\n\n'
      'Thank you.';
  return Uri(
    scheme: 'mailto',
    path: kSuperAdminResetEmail,
    query:
        'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
  );
}

Future<void> showForgotPasswordSheet(
  BuildContext context, {
  String initialEmail = '',
  String roleLabel = 'Admin',
  Color accentColor = AppColors.royalBlue,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ForgotPasswordSheet(
      initialEmail: initialEmail,
      roleLabel: roleLabel,
      accentColor: accentColor,
    ),
  );
}

class _ForgotPasswordSheet extends ConsumerStatefulWidget {
  final String initialEmail;
  final String roleLabel;
  final Color accentColor;

  const _ForgotPasswordSheet({
    required this.initialEmail,
    required this.roleLabel,
    required this.accentColor,
  });

  @override
  ConsumerState<_ForgotPasswordSheet> createState() => _ForgotPasswordSheetState();
}

class _ForgotPasswordSheetState extends ConsumerState<_ForgotPasswordSheet> {
  late final TextEditingController _emailCtrl;
  final _formKey = GlobalKey<FormState>();
  bool _sending = false;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchResetMail() async {
    final mailtoUri = buildSuperAdminResetMailtoUri(
      requesterEmail: _emailCtrl.text,
      roleLabel: widget.roleLabel,
    );
    try {
      await launchUrl(mailtoUri, mode: LaunchMode.externalApplication)
          .timeout(const Duration(milliseconds: 400));
    } catch (_) {
      // Headless browsers / devices without a mail client still show confirmation cleanly.
    }
  }

  Future<void> _sendToSuperAdmin() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _sending = true);
    final requesterEmail = _emailCtrl.text.trim();
    ref.read(passwordResetRequestsProvider.notifier).submit(
          requesterEmail: requesterEmail,
          roleLabel: widget.roleLabel,
        );
    await _launchResetMail();

    if (!mounted) return;
    setState(() {
      _sending = false;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkSurface : Colors.white;
    final primary = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _sent ? 'Reset Request Sent' : 'Reset Password',
              style: AppTypography.bold(size: 20, color: primary),
            ),
            const SizedBox(height: 6),
            Text(
              _sent
                  ? 'Password reset request for ${_emailCtrl.text.trim()} has been sent to $kSuperAdminResetEmail (handled by Super Admin).'
                  : 'Password reset requests are sent directly to Super Admin for verification and credential reissue.',
              style: AppTypography.regular(size: 13.5, color: secondary),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: widget.accentColor.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: widget.accentColor.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.mark_email_read_outlined,
                    size: 18,
                    color: widget.accentColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Super Admin Support Mail',
                          style: AppTypography.medium(
                            size: 11,
                            color: secondary,
                          ),
                        ),
                        Text(
                          kSuperAdminResetEmail,
                          style: AppTypography.semiBold(
                            size: 13,
                            color: primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_sent)
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrimaryButton(
                    label: 'Done',
                    color: widget.accentColor,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _launchResetMail,
                    icon: const Icon(Icons.open_in_new_rounded, size: 16),
                    label: const Text('Open Mail Client Again'),
                  ),
                ],
              )
            else
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Your Registered Email',
                      hint: 'name@mkc.edu',
                      controller: _emailCtrl,
                      prefixIcon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null ||
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    PrimaryButton(
                      label: 'Send Mail to Super Admin',
                      icon: Icons.send_rounded,
                      loading: _sending,
                      color: widget.accentColor,
                      onPressed: _sendToSuperAdmin,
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
