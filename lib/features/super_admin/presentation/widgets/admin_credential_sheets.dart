import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Opens the Super-Admin-only modal to create a new Institution with separate email ID,
/// Super-Admin-assigned password, registered contact phone, and initial access toggle.
Future<void> showAddInstitutionSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddInstitutionSheetBody(hostContext: context),
  );
}

/// Opens the Super-Admin-only modal to edit an Institution's name, short code,
/// contact phone number, email ID, or crest color.
Future<void> showEditInstitutionSheet(
  BuildContext context,
  InstitutionItem institution,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _EditInstitutionSheetBody(
      hostContext: context,
      institution: institution,
    ),
  );
}

/// Opens the Super-Admin-only modal to register a new Admission Admin account.
Future<void> showAddAdmissionAdminSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AdminAccountFormSheetBody(
      hostContext: context,
      isSuperAdmin: false,
    ),
  );
}

/// Opens the Super-Admin-only modal to register an additional Super Admin account.
Future<void> showAddSuperAdminSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AdminAccountFormSheetBody(
      hostContext: context,
      isSuperAdmin: true,
    ),
  );
}

/// Opens the Super-Admin-only modal to edit an Admission Admin or Super Admin's
/// name, email ID, or phone number.
Future<void> showEditAdminAccountSheet({
  required BuildContext context,
  required bool isSuperAdmin,
  required String accountId,
  required String initialName,
  required String initialEmail,
  required String initialPhone,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _EditAdminAccountSheetBody(
      hostContext: context,
      isSuperAdmin: isSuperAdmin,
      accountId: accountId,
      initialName: initialName,
      initialEmail: initialEmail,
      initialPhone: initialPhone,
    ),
  );
}

/// Opens a modal for Super Admin ONLY to set/change an Institution or Admission Admin password.
Future<void> showChangeAdminPasswordSheet({
  required BuildContext context,
  required String accountLabel,
  required String accountEmail,
  required ValueChanged<String> onPasswordSaved,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ChangePasswordSheetBody(
      hostContext: context,
      accountLabel: accountLabel,
      accountEmail: accountEmail,
      onPasswordSaved: onPasswordSaved,
    ),
  );
}

/// Prompts Super Admin to confirm permanently deleting an admission enquiry
/// record (along with its cascaded history, comments, and follow-ups).
/// Returns `true` if the enquiry was deleted.
Future<bool> showDeleteAdmissionDialog({
  required BuildContext context,
  required WidgetRef ref,
  required AdmissionRecord record,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete Admission Enquiry?'),
      content: Text(
        'Permanently delete ${record.studentName} (${record.admissionId}) for ${record.courseName}?\n\n'
        'This removes the enquiry record, status history, processing comments, and follow-ups. This action cannot be undone.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.statusDenied,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Delete Enquiry'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  final ok = ref.read(admissionsProvider.notifier).deleteAdmission(
        byRole: AdminRole.superAdmin,
        admissionId: record.admissionId,
        onPersistError: (err) {
          messenger
            ?..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text('Could not delete enquiry: $err'),
                backgroundColor: AppColors.statusDenied,
              ),
            );
        },
      );
  if (ok) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text('Deleted admission enquiry ${record.admissionId}.'),
      ),
    );
  }
  return ok;
}

/// Opens a Super-Admin-only sheet to hide/unhide an admission from
/// Admission Admin, Institution, Both, or make Visible to All.
Future<void> showVisibilityControlSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AdmissionRecord record,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
  final secondaryText =
      isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      void applyVisibility({
        required bool hideAdmission,
        required bool hideInstitution,
        required String message,
      }) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        ref.read(admissionsProvider.notifier).setAdmissionVisibility(
              byRole: AdminRole.superAdmin,
              admissionId: record.admissionId,
              hideFromAdmissionAdmin: hideAdmission,
              hideFromInstitutionAdmin: hideInstitution,
              onPersistError: (err) {
                messenger
                  ?..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('Could not update visibility: $err'),
                      backgroundColor: AppColors.statusDenied,
                    ),
                  );
              },
            );
        Navigator.pop(ctx);
        messenger?.showSnackBar(
          SnackBar(content: Text('${record.admissionId}: $message')),
        );
      }

      return SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Data Visibility (${record.admissionId})',
                style: AppTypography.bold(size: 18, color: primaryText),
              ),
              const SizedBox(height: 4),
              Text(
                'Choose who should NOT see ${record.studentName}\'s record, or unhide it for everyone.',
                style: AppTypography.regular(size: 12.5, color: secondaryText),
              ),
              const SizedBox(height: 14),
              _VisibilityOptionTile(
                title: 'Hide to Admission Admin',
                subtitle: 'Only Institution Admin & Super Admin can view',
                icon: Icons.visibility_off_outlined,
                color: AppColors.royalBlue,
                selected: record.hiddenFromAdmissionAdmin &&
                    !record.hiddenFromInstitutionAdmin,
                onTap: () => applyVisibility(
                  hideAdmission: true,
                  hideInstitution: false,
                  message: 'Hidden from Admission Admin',
                ),
              ),
              _VisibilityOptionTile(
                title: 'Hide to Institution',
                subtitle: 'Only Admission Admin & Super Admin can view',
                icon: Icons.domain_disabled_rounded,
                color: const Color(0xFFD97706),
                selected: !record.hiddenFromAdmissionAdmin &&
                    record.hiddenFromInstitutionAdmin,
                onTap: () => applyVisibility(
                  hideAdmission: false,
                  hideInstitution: true,
                  message: 'Hidden from Institution',
                ),
              ),
              _VisibilityOptionTile(
                title: 'Hide to Both',
                subtitle: 'Hidden from both Admission Admin & Institution',
                icon: Icons.lock_person_outlined,
                color: AppColors.statusDenied,
                selected: record.hiddenFromAdmissionAdmin &&
                    record.hiddenFromInstitutionAdmin,
                onTap: () => applyVisibility(
                  hideAdmission: true,
                  hideInstitution: true,
                  message: 'Hidden from Both',
                ),
              ),
              _VisibilityOptionTile(
                title: 'Unhide (Visible to All)',
                subtitle: 'Restore visibility for both Admission Admin & Institution',
                icon: Icons.visibility_rounded,
                color: AppColors.statusCompleted,
                selected: !record.hiddenFromAdmissionAdmin &&
                    !record.hiddenFromInstitutionAdmin,
                onTap: () => applyVisibility(
                  hideAdmission: false,
                  hideInstitution: false,
                  message: 'Visible to All',
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _VisibilityOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _VisibilityOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.11)
                : (isDark ? AppColors.darkInputFill : const Color(0xFFF6F9FE)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.semiBold(size: 13.5, color: primaryText),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.regular(size: 12, color: secondaryText),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check_circle_rounded, color: color, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddInstitutionSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;

  const _AddInstitutionSheetBody({required this.hostContext});

  @override
  ConsumerState<_AddInstitutionSheetBody> createState() =>
      _AddInstitutionSheetBodyState();
}

class _AddInstitutionSheetBodyState
    extends ConsumerState<_AddInstitutionSheetBody> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _accessEnabled = true;
  Color _crestColor = AppColors.royalBlue;
  String? _errorText;

  static const _palette = [
    AppColors.royalBlue,
    AppColors.violet,
    AppColors.statusCompleted,
    Color(0xFF0284C7),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF0D9488),
    Color(0xFF4338CA),
  ];

  @override
  void initState() {
    super.initState();
    final used = ref
        .read(admissionsProvider)
        .institutions
        .map((i) => i.crestColor.toARGB32())
        .toSet();
    for (final c in _palette) {
      if (!used.contains(c.toARGB32())) {
        _crestColor = c;
        break;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim().toUpperCase();
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final password = _passwordCtrl.text.trim();

    if (name.isEmpty || code.isEmpty || phone.isEmpty || email.isEmpty) {
      setState(() => _errorText = 'All institution fields are required.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorText = 'Enter a valid email ID for the institution.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _errorText = 'Password must be at least 6 characters (set by Super Admin).',
      );
      return;
    }

    final existing = ref.read(admissionsProvider).institutions;
    final duplicate = existing.any(
      (i) =>
          i.shortCode.toUpperCase() == code ||
          i.name.toLowerCase() == name.toLowerCase() ||
          i.email.toLowerCase() == email,
    );
    if (duplicate) {
      setState(
        () => _errorText = 'An institution with this name, code, or email ID already exists.',
      );
      return;
    }

    final created = ref.read(admissionsProvider.notifier).addInstitution(
          byRole: AdminRole.superAdmin,
          name: name,
          shortCode: code,
          contactPhone: phone,
          email: email,
          password: password,
          crestColor: _crestColor,
          isActive: _accessEnabled,
        );

    if (created == null) {
      setState(() => _errorText = 'Only Super Admin can register institutions.');
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(widget.hostContext).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${created.name} (${created.shortCode}) • ID: ${created.email}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Add New Institution',
                style: AppTypography.bold(size: 18, color: primaryText),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Institution Name',
                hint: 'e.g. MKC School of Architecture',
                prefixIcon: Icons.apartment_rounded,
                controller: _nameCtrl,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Short Code',
                      hint: 'e.g. MSA',
                      prefixIcon: Icons.tag_rounded,
                      controller: _codeCtrl,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Institution Number (Call/SMS)',
                      hint: '+91 98470 00000',
                      prefixIcon: Icons.phone_outlined,
                      controller: _phoneCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Institution Login ID (Email)',
                hint: 'arch.admin@mkc.edu',
                prefixIcon: Icons.email_outlined,
                controller: _emailCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Password (Set by Super Admin)',
                hint: 'Minimum 6 characters',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                controller: _passwordCtrl,
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Enable Institution Access',
                    style: AppTypography.medium(size: 13.5, color: primaryText),
                  ),
                  subtitle: const Text(
                    'Allow this institution admin to sign in immediately',
                  ),
                  value: _accessEnabled,
                  onChanged: (v) => setState(() => _accessEnabled = v),
                ),
              ),
              const SizedBox(height: 8),
              Text('Crest Accent Color', style: AppTypography.semiBold(size: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: _palette.map((c) {
                  final selected = _crestColor == c;
                  return GestureDetector(
                    onTap: () => setState(() => _crestColor = c),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: primaryText, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: AppTypography.medium(
                    size: 12.5,
                    color: AppColors.statusDenied,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.violet,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Save Institution'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditInstitutionSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;
  final InstitutionItem institution;

  const _EditInstitutionSheetBody({
    required this.hostContext,
    required this.institution,
  });

  @override
  ConsumerState<_EditInstitutionSheetBody> createState() =>
      _EditInstitutionSheetBodyState();
}

class _EditInstitutionSheetBodyState
    extends ConsumerState<_EditInstitutionSheetBody> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late Color _crestColor;
  String? _errorText;

  static const _palette = [
    AppColors.royalBlue,
    AppColors.violet,
    AppColors.statusCompleted,
    Color(0xFF0284C7),
    Color(0xFFD97706),
    Color(0xFFE11D48),
    Color(0xFF0D9488),
    Color(0xFF4338CA),
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.institution.name);
    _codeCtrl = TextEditingController(text: widget.institution.shortCode);
    _phoneCtrl = TextEditingController(text: widget.institution.contactPhone);
    _emailCtrl = TextEditingController(text: widget.institution.email);
    _crestColor = widget.institution.crestColor;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim().toUpperCase();
    final phone = _phoneCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();

    if (name.isEmpty || code.isEmpty || phone.isEmpty || email.isEmpty) {
      setState(() => _errorText = 'All institution fields are required.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorText = 'Enter a valid email ID for the institution.');
      return;
    }

    final ok = ref.read(admissionsProvider.notifier).updateInstitutionDetails(
          byRole: AdminRole.superAdmin,
          institutionId: widget.institution.id,
          name: name,
          shortCode: code,
          contactPhone: phone,
          email: email,
          crestColor: _crestColor,
        );
    if (!ok) {
      setState(
        () => _errorText =
            'Another institution already uses this short code or email ID.',
      );
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(widget.hostContext).showSnackBar(
      SnackBar(content: Text('Updated details for $name ($code)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Edit Institution Admin Details',
                style: AppTypography.bold(size: 18, color: primaryText),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Institution Name',
                hint: 'e.g. MKC School of Architecture',
                prefixIcon: Icons.apartment_rounded,
                controller: _nameCtrl,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Short Code',
                      hint: 'e.g. MSA',
                      prefixIcon: Icons.tag_rounded,
                      controller: _codeCtrl,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: AppTextField(
                      label: 'Contact Phone',
                      hint: '+91 495 296 1106',
                      prefixIcon: Icons.phone_outlined,
                      controller: _phoneCtrl,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Institution Email ID',
                hint: 'arch.admin@mkc.edu',
                prefixIcon: Icons.email_outlined,
                controller: _emailCtrl,
              ),
              const SizedBox(height: 12),
              Text(
                'Crest Accent Colour',
                style: AppTypography.semiBold(size: 12.5, color: primaryText),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                children: _palette.map((color) {
                  final selected = _crestColor.toARGB32() == color.toARGB32();
                  return GestureDetector(
                    onTap: () => setState(() => _crestColor = color),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(color: primaryText, width: 2.5)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: AppTypography.medium(
                    size: 12.5,
                    color: AppColors.statusDenied,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.violet,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditAdminAccountSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;
  final bool isSuperAdmin;
  final String accountId;
  final String initialName;
  final String initialEmail;
  final String initialPhone;

  const _EditAdminAccountSheetBody({
    required this.hostContext,
    required this.isSuperAdmin,
    required this.accountId,
    required this.initialName,
    required this.initialEmail,
    required this.initialPhone,
  });

  @override
  ConsumerState<_EditAdminAccountSheetBody> createState() =>
      _EditAdminAccountSheetBodyState();
}

class _EditAdminAccountSheetBodyState
    extends ConsumerState<_EditAdminAccountSheetBody> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _emailCtrl = TextEditingController(text: widget.initialEmail);
    _phoneCtrl = TextEditingController(text: widget.initialPhone);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final roleTitle = widget.isSuperAdmin ? 'Super Admin' : 'Admission Admin';
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final phone = _phoneCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || phone.isEmpty) {
      setState(() => _errorText = 'Name, email ID, and phone number are required.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorText = 'Enter a valid email ID.');
      return;
    }

    final notifier = ref.read(admissionsProvider.notifier);
    final ok = widget.isSuperAdmin
        ? notifier.updateSuperAdminDetails(
            byRole: AdminRole.superAdmin,
            superAdminId: widget.accountId,
            name: name,
            email: email,
            phoneNumber: phone,
          )
        : notifier.updateAdmissionAdminDetails(
            byRole: AdminRole.superAdmin,
            adminId: widget.accountId,
            name: name,
            email: email,
            phoneNumber: phone,
          );

    if (!ok) {
      setState(
        () => _errorText = 'Another $roleTitle already uses this email ID.',
      );
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(widget.hostContext).showSnackBar(
      SnackBar(content: Text('Updated $roleTitle details for $name')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final isSuper = widget.isSuperAdmin;
    final accent = isSuper ? AppColors.deepNavy : AppColors.royalBlue;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isSuper ? 'Edit Super Admin Details' : 'Edit Admission Admin Details',
                style: AppTypography.bold(size: 18, color: primaryText),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Full Name',
                hint: 'Enter full name',
                prefixIcon: Icons.person_outline_rounded,
                controller: _nameCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: isSuper
                    ? 'Super Admin ID (Email)'
                    : 'Admission Admin ID (Email)',
                hint: 'name@mkc.edu',
                prefixIcon: Icons.email_outlined,
                controller: _emailCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Phone Number',
                hint: '+91 98470 22222',
                prefixIcon: Icons.phone_outlined,
                controller: _phoneCtrl,
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: AppTypography.medium(
                    size: 12.5,
                    color: AppColors.statusDenied,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Save Changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminAccountFormSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;
  final bool isSuperAdmin;

  const _AdminAccountFormSheetBody({
    required this.hostContext,
    required this.isSuperAdmin,
  });

  @override
  ConsumerState<_AdminAccountFormSheetBody> createState() =>
      _AdminAccountFormSheetBodyState();
}

class _AdminAccountFormSheetBodyState
    extends ConsumerState<_AdminAccountFormSheetBody> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _accessEnabled = true;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final roleTitle = widget.isSuperAdmin ? 'Super Admin' : 'Admission Admin';
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    final phone = _phoneCtrl.text.trim();
    final password = _passwordCtrl.text.trim();

    if (name.isEmpty || email.isEmpty || phone.isEmpty) {
      setState(() => _errorText = 'All $roleTitle fields are required.');
      return;
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _errorText = 'Enter a valid email ID.');
      return;
    }
    if (password.length < 6) {
      setState(
        () => _errorText =
            'Password must be at least 6 characters (set by Super Admin).',
      );
      return;
    }

    final state = ref.read(admissionsProvider);
    final duplicate = widget.isSuperAdmin
        ? state.superAdmins.any((s) => s.email.toLowerCase() == email)
        : state.admissionAdmins.any((a) => a.email.toLowerCase() == email);
    if (duplicate) {
      setState(
        () => _errorText = 'A $roleTitle with this email ID already exists.',
      );
      return;
    }

    final notifier = ref.read(admissionsProvider.notifier);
    final String? createdLabel;
    if (widget.isSuperAdmin) {
      final created = notifier.addSuperAdmin(
        byRole: AdminRole.superAdmin,
        name: name,
        email: email,
        phoneNumber: phone,
        password: password,
        isActive: _accessEnabled,
      );
      createdLabel =
          created == null ? null : '${created.name} (${created.email})';
    } else {
      final created = notifier.addAdmissionAdmin(
        byRole: AdminRole.superAdmin,
        name: name,
        email: email,
        phoneNumber: phone,
        password: password,
        isActive: _accessEnabled,
      );
      createdLabel =
          created == null ? null : '${created.name} (${created.email})';
    }

    if (createdLabel == null) {
      setState(() => _errorText = 'Only Super Admin can create $roleTitle accounts.');
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(widget.hostContext).showSnackBar(
      SnackBar(content: Text('Added $roleTitle $createdLabel')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final isSuper = widget.isSuperAdmin;
    final accent = isSuper ? AppColors.deepNavy : AppColors.royalBlue;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isSuper ? 'Add Super Admin' : 'Add Admission Admin',
                style: AppTypography.bold(size: 18, color: primaryText),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Full Name',
                hint: isSuper ? 'e.g. Dr. Nadeem Hashmi' : 'e.g. Rahul Menon',
                prefixIcon: Icons.person_outline_rounded,
                controller: _nameCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: isSuper
                    ? 'Super Admin ID (Email)'
                    : 'Admission Admin ID (Email)',
                hint: isSuper ? 'nadeem.super@mkc.edu' : 'rahul.admissions@mkc.edu',
                prefixIcon: Icons.email_outlined,
                controller: _emailCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Phone Number',
                hint: '+91 98470 22222',
                prefixIcon: Icons.phone_outlined,
                controller: _phoneCtrl,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Password (Set by Super Admin)',
                hint: 'Minimum 6 characters',
                prefixIcon: Icons.lock_outline_rounded,
                isPassword: true,
                controller: _passwordCtrl,
              ),
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isSuper
                        ? 'Enable Super Admin Access'
                        : 'Enable Admission Admin Access',
                    style: AppTypography.medium(size: 13.5, color: primaryText),
                  ),
                  value: _accessEnabled,
                  onChanged: (v) => setState(() => _accessEnabled = v),
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: AppTypography.medium(
                    size: 12.5,
                    color: AppColors.statusDenied,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(isSuper ? 'Save Super Admin' : 'Save Admission Admin'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordSheetBody extends StatefulWidget {
  final BuildContext hostContext;
  final String accountLabel;
  final String accountEmail;
  final ValueChanged<String> onPasswordSaved;

  const _ChangePasswordSheetBody({
    required this.hostContext,
    required this.accountLabel,
    required this.accountEmail,
    required this.onPasswordSaved,
  });

  @override
  State<_ChangePasswordSheetBody> createState() =>
      _ChangePasswordSheetBodyState();
}

class _ChangePasswordSheetBodyState extends State<_ChangePasswordSheetBody> {
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final p = _passCtrl.text.trim();
    final c = _confirmCtrl.text.trim();
    if (p.length < 6) {
      setState(() => _errorText = 'New password must be at least 6 characters.');
      return;
    }
    if (p != c) {
      setState(() => _errorText = 'Passwords do not match.');
      return;
    }
    widget.onPasswordSaved(p);
    Navigator.pop(context);
    ScaffoldMessenger.of(widget.hostContext).showSnackBar(
      SnackBar(content: Text('Updated password for ${widget.accountEmail}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Change Password (Super Admin Only)',
              style: AppTypography.bold(size: 18, color: primaryText),
            ),
            const SizedBox(height: 3),
            Text(
              '${widget.accountLabel} • ${widget.accountEmail}',
              style: AppTypography.regular(size: 12.5, color: secondaryText),
            ),
            const SizedBox(height: 14),
            AppTextField(
              label: 'New Password',
              hint: 'Minimum 6 characters',
              prefixIcon: Icons.lock_outline_rounded,
              isPassword: true,
              controller: _passCtrl,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Confirm New Password',
              hint: 'Re-enter new password',
              prefixIcon: Icons.lock_reset_rounded,
              isPassword: true,
              controller: _confirmCtrl,
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: AppTypography.medium(
                  size: 12.5,
                  color: AppColors.statusDenied,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.violet,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Update Password'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Super-Admin-only confirmation dialog before deleting an institution and its courses.
Future<bool> showDeleteInstitutionConfirmDialog({
  required BuildContext context,
  required WidgetRef ref,
  required InstitutionItem institution,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final state = ref.read(admissionsProvider);
  if (!MkcSupabaseService.isEnabled && state.institutions.length <= 1) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text('At least one institution must remain active in MKC.'),
      ),
    );
    return false;
  }

  final courseCount = state.coursesForInstitution(institution.id).length;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete Institution?'),
      content: Text(
        'Remove ${institution.name} (${institution.shortCode}) and its $courseCount course(s)? '
        'Its existing admission applications will stay preserved in archive history.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.statusDenied,
            foregroundColor: Colors.white,
          ),
          child: const Text('Delete Institution'),
        ),
      ],
    ),
  );

  if (confirmed != true) return false;

  final ok = ref.read(admissionsProvider.notifier).deleteInstitution(
        byRole: AdminRole.superAdmin,
        institutionId: institution.id,
      );
  if (ok) {
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted institution ${institution.name} (${institution.shortCode})'),
          backgroundColor: AppColors.statusDenied,
        ),
      );
  }
  return ok;
}

/// Super-Admin-only confirmation dialog before deleting an Admission Admin or Super Admin account.
Future<bool> showDeleteAdminConfirmDialog({
  required BuildContext context,
  required String roleLabel,
  required String name,
  required String email,
  required bool Function() onConfirmDelete,
  String? blockedMessage,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (blockedMessage != null) {
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(blockedMessage),
          backgroundColor: AppColors.statusDenied,
        ),
      );
    return false;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete $roleLabel?'),
      content: Text(
        'Remove $roleLabel account "$name" ($email)? Their login access will be revoked immediately, and all existing admission enquiries will remain preserved.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.statusDenied,
            foregroundColor: Colors.white,
          ),
          child: Text('Delete $roleLabel'),
        ),
      ],
    ),
  );

  if (confirmed != true) return false;
  final ok = onConfirmDelete();
  if (ok) {
    messenger
      ?..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted $roleLabel $name ($email)'),
          backgroundColor: AppColors.statusDenied,
        ),
      );
  }
  return ok;
}
