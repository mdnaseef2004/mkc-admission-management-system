import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import 'widgets/admin_credential_sheets.dart';

enum _AdminFilter { all, admission, superAdmin, institution }

/// Unified Admin Records screen showing credentials (Email ID, Password, Name, Phone)
/// for Admission Admins, Super Admins, and Institution Admins, restricted strictly to Super Admin.
class SuperAdminRecordsScreen extends ConsumerStatefulWidget {
  const SuperAdminRecordsScreen({super.key});

  @override
  ConsumerState<SuperAdminRecordsScreen> createState() =>
      _SuperAdminRecordsScreenState();
}

class _SuperAdminRecordsScreenState
    extends ConsumerState<SuperAdminRecordsScreen> {
  _AdminFilter _filter = _AdminFilter.all;
  final Set<String> _revealedPasswords = {};

  Future<void> _launchContact(Uri uri, String fallback) async {
    try {
      final ok = await launchUrl(uri);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallback: ${uri.path}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallback: ${uri.path}')),
        );
      }
    }
  }

  Widget _accessChip(bool active) => AccessStatusBadge(enabled: active);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final session = ref.watch(authSessionProvider);
    final currentEmail = session?.email.toLowerCase();
    final admissionAdmins = state.admissionAdmins;
    final superAdmins = state.superAdmins;
    final institutions = state.institutions;
    final showAdmissions =
        _filter == _AdminFilter.all || _filter == _AdminFilter.admission;
    final showSuperAdmins =
        _filter == _AdminFilter.all || _filter == _AdminFilter.superAdmin;
    final showInstitutions =
        _filter == _AdminFilter.all || _filter == _AdminFilter.institution;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Records'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'All Admin IDs & Passwords',
                          style: AppTypography.bold(size: 19, color: primaryText),
                        ),
                        Text(
                          '${admissionAdmins.length} Admission Admins • ${superAdmins.length} Super Admins • ${institutions.length} Institution Admins (passwords managed exclusively by Super Admin)',
                          style: AppTypography.regular(
                            size: 12.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => showAddAdmissionAdminSheet(context),
                          icon: const Icon(Icons.person_add_alt_1_rounded, size: 17),
                          label: const Text('Add Admission Admin'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.royalBlue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => showAddSuperAdminSheet(context),
                          icon: const Icon(Icons.admin_panel_settings_rounded, size: 17),
                          label: const Text('Add Super Admin'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.deepNavy,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => showAddInstitutionSheet(context),
                          icon: const Icon(Icons.add_business_rounded, size: 17),
                          label: const Text('Add Institution'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.violet,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(
                          'All (${admissionAdmins.length + superAdmins.length + institutions.length})',
                        ),
                        selected: _filter == _AdminFilter.all,
                        onSelected: (_) =>
                            setState(() => _filter = _AdminFilter.all),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Admission Admins (${admissionAdmins.length})'),
                        selected: _filter == _AdminFilter.admission,
                        onSelected: (_) =>
                            setState(() => _filter = _AdminFilter.admission),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Super Admins (${superAdmins.length})'),
                        selected: _filter == _AdminFilter.superAdmin,
                        onSelected: (_) =>
                            setState(() => _filter = _AdminFilter.superAdmin),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text('Institution Admins (${institutions.length})'),
                        selected: _filter == _AdminFilter.institution,
                        onSelected: (_) =>
                            setState(() => _filter = _AdminFilter.institution),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                if (showAdmissions) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Admission Admins',
                      style: AppTypography.semiBold(size: 15, color: primaryText),
                    ),
                  ),
                  ...admissionAdmins.map((admin) {
                    final revealed = _revealedPasswords.contains(admin.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor:
                                          AppColors.royalBlue.withValues(alpha: 0.14),
                                      child: const Icon(
                                        Icons.support_agent_rounded,
                                        color: AppColors.royalBlue,
                                        size: 20,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          admin.name,
                                          style: AppTypography.bold(
                                            size: 15,
                                            color: primaryText,
                                          ),
                                        ),
                                        Text(
                                          'Admission Admin',
                                          style: AppTypography.regular(
                                            size: 12,
                                            color: AppColors.royalBlue,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                _accessChip(admin.isActive),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _CredentialLine(
                              label: 'Email ID',
                              value: admin.email,
                            ),
                            _CredentialLine(
                              label: 'Phone',
                              value: admin.phoneNumber,
                            ),
                            _PasswordLine(
                              password: admin.password,
                              revealed: revealed,
                              onToggleReveal: () => setState(() {
                                if (revealed) {
                                  _revealedPasswords.remove(admin.id);
                                } else {
                                  _revealedPasswords.add(admin.id);
                                }
                              }),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(scheme: 'tel', path: admin.phoneNumber),
                                    'Call Admission Admin',
                                  ),
                                  icon: const Icon(Icons.call_rounded, size: 15),
                                  label: const Text('Call'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(scheme: 'sms', path: admin.phoneNumber),
                                    'Message Admission Admin',
                                  ),
                                  icon: const Icon(Icons.sms_outlined, size: 15),
                                  label: const Text('Message'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showEditAdminAccountSheet(
                                    context: context,
                                    isSuperAdmin: false,
                                    accountId: admin.id,
                                    initialName: admin.name,
                                    initialEmail: admin.email,
                                    initialPhone: admin.phoneNumber,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text('Edit Details'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showChangeAdminPasswordSheet(
                                    context: context,
                                    accountLabel: admin.name,
                                    accountEmail: admin.email,
                                    onPasswordSaved: (newPass) => ref
                                        .read(admissionsProvider.notifier)
                                        .updateAdmissionAdminPassword(
                                          byRole: AdminRole.superAdmin,
                                          adminId: admin.id,
                                          newPassword: newPass,
                                        ),
                                  ),
                                  icon: const Icon(Icons.lock_reset_rounded, size: 15),
                                  label: const Text('Change Password'),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () {
                                    final nextActive = !admin.isActive;
                                    final messenger = ScaffoldMessenger.maybeOf(context);
                                    ref
                                        .read(admissionsProvider.notifier)
                                        .toggleAdmissionAdminAccess(
                                          byRole: AdminRole.superAdmin,
                                          adminId: admin.id,
                                          isActive: nextActive,
                                          onPersistError: (err) {
                                            messenger
                                              ?..clearSnackBars()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text('Failed to update access: $err'),
                                                  backgroundColor: AppColors.statusDenied,
                                                ),
                                              );
                                          },
                                        );
                                    messenger
                                      ?..clearSnackBars()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            nextActive
                                                ? 'Enabled access for ${admin.name}'
                                                : 'Disabled access for ${admin.name}',
                                          ),
                                          backgroundColor: nextActive
                                              ? AppColors.statusCompleted
                                              : AppColors.statusDenied,
                                        ),
                                      );
                                  },
                                  icon: Icon(
                                    admin.isActive
                                        ? Icons.block_rounded
                                        : Icons.check_circle_outline_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    admin.isActive
                                        ? 'Disable Access'
                                        : 'Enable Access',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showDeleteAdminConfirmDialog(
                                    context: context,
                                    roleLabel: 'Admission Admin',
                                    name: admin.name,
                                    email: admin.email,
                                    onConfirmDelete: () => ref
                                        .read(admissionsProvider.notifier)
                                        .deleteAdmissionAdmin(
                                          byRole: AdminRole.superAdmin,
                                          adminId: admin.id,
                                        ),
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('Delete'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.statusDenied,
                                    side: const BorderSide(
                                      color: AppColors.statusDenied,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
                if (showSuperAdmins) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Super Admins',
                      style: AppTypography.semiBold(size: 15, color: primaryText),
                    ),
                  ),
                  ...superAdmins.map((superAdmin) {
                    final revealed = _revealedPasswords.contains(superAdmin.id);
                    final isCurrentUser = currentEmail != null &&
                        superAdmin.email.toLowerCase() == currentEmail;
                    final isLastSuper = superAdmins.length <= 1;
                    final deleteBlockedMsg = isLastSuper
                        ? 'At least one Super Admin account must remain active.'
                        : isCurrentUser
                            ? 'You cannot delete the currently signed-in Super Admin account.'
                            : null;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: AppColors.deepNavy
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: const Icon(
                                        Icons.admin_panel_settings_rounded,
                                        color: AppColors.deepNavy,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isCurrentUser
                                              ? '${superAdmin.name} (You)'
                                              : superAdmin.name,
                                          style: AppTypography.bold(
                                            size: 15,
                                            color: primaryText,
                                          ),
                                        ),
                                        Text(
                                          'Super Admin',
                                          style: AppTypography.regular(
                                            size: 12,
                                            color: AppColors.violet,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                _accessChip(superAdmin.isActive),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _CredentialLine(
                              label: 'Email ID',
                              value: superAdmin.email,
                            ),
                            _CredentialLine(
                              label: 'Phone',
                              value: superAdmin.phoneNumber,
                            ),
                            _PasswordLine(
                              password: superAdmin.password,
                              revealed: revealed,
                              onToggleReveal: () => setState(() {
                                if (revealed) {
                                  _revealedPasswords.remove(superAdmin.id);
                                } else {
                                  _revealedPasswords.add(superAdmin.id);
                                }
                              }),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(
                                      scheme: 'tel',
                                      path: superAdmin.phoneNumber,
                                    ),
                                    'Call Super Admin',
                                  ),
                                  icon: const Icon(Icons.call_rounded, size: 15),
                                  label: const Text('Call'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(
                                      scheme: 'sms',
                                      path: superAdmin.phoneNumber,
                                    ),
                                    'Message Super Admin',
                                  ),
                                  icon: const Icon(Icons.sms_outlined, size: 15),
                                  label: const Text('Message'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showEditAdminAccountSheet(
                                    context: context,
                                    isSuperAdmin: true,
                                    accountId: superAdmin.id,
                                    initialName: superAdmin.name,
                                    initialEmail: superAdmin.email,
                                    initialPhone: superAdmin.phoneNumber,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text('Edit Details'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showChangeAdminPasswordSheet(
                                    context: context,
                                    accountLabel: superAdmin.name,
                                    accountEmail: superAdmin.email,
                                    onPasswordSaved: (newPass) => ref
                                        .read(admissionsProvider.notifier)
                                        .updateSuperAdminPassword(
                                          byRole: AdminRole.superAdmin,
                                          superAdminId: superAdmin.id,
                                          newPassword: newPass,
                                        ),
                                  ),
                                  icon: const Icon(Icons.lock_reset_rounded, size: 15),
                                  label: const Text('Change Password'),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () {
                                    final nextActive = !superAdmin.isActive;
                                    final messenger = ScaffoldMessenger.maybeOf(context);
                                    final ok = ref
                                        .read(admissionsProvider.notifier)
                                        .toggleSuperAdminAccess(
                                          byRole: AdminRole.superAdmin,
                                          superAdminId: superAdmin.id,
                                          isActive: nextActive,
                                          currentActorEmail: currentEmail,
                                          onPersistError: (err) {
                                            messenger
                                              ?..clearSnackBars()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text('Failed to update access: $err'),
                                                  backgroundColor: AppColors.statusDenied,
                                                ),
                                              );
                                          },
                                        );
                                    if (!ok) {
                                      messenger
                                        ?..clearSnackBars()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Cannot disable the active signed-in or last remaining Super Admin.',
                                            ),
                                          ),
                                        );
                                    } else {
                                      messenger
                                        ?..clearSnackBars()
                                        ..showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              nextActive
                                                  ? 'Enabled access for ${superAdmin.name}'
                                                  : 'Disabled access for ${superAdmin.name}',
                                            ),
                                            backgroundColor: nextActive
                                                ? AppColors.statusCompleted
                                                : AppColors.statusDenied,
                                          ),
                                        );
                                    }
                                  },
                                  icon: Icon(
                                    superAdmin.isActive
                                        ? Icons.block_rounded
                                        : Icons.check_circle_outline_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    superAdmin.isActive
                                        ? 'Disable Access'
                                        : 'Enable Access',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showDeleteAdminConfirmDialog(
                                    context: context,
                                    roleLabel: 'Super Admin',
                                    name: superAdmin.name,
                                    email: superAdmin.email,
                                    blockedMessage: deleteBlockedMsg,
                                    onConfirmDelete: () => ref
                                        .read(admissionsProvider.notifier)
                                        .deleteSuperAdmin(
                                          byRole: AdminRole.superAdmin,
                                          superAdminId: superAdmin.id,
                                          currentActorEmail: currentEmail,
                                        ),
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('Delete'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.statusDenied,
                                    side: const BorderSide(
                                      color: AppColors.statusDenied,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                ],
                if (showInstitutions) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Institution Admins',
                      style: AppTypography.semiBold(size: 15, color: primaryText),
                    ),
                  ),
                  ...institutions.map((inst) {
                    final revealed = _revealedPasswords.contains(inst.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color:
                                        inst.crestColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Center(
                                    child: Text(
                                      inst.shortCode,
                                      style: AppTypography.bold(
                                        size: 11.5,
                                        color: inst.crestColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            inst.name,
                                            style: AppTypography.bold(
                                              size: 15,
                                              color: primaryText,
                                            ),
                                          ),
                                          _accessChip(inst.isActive),
                                        ],
                                      ),
                                      Text(
                                        'Institution Admin (${inst.shortCode})',
                                        style: AppTypography.regular(
                                          size: 12,
                                          color: inst.crestColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            _CredentialLine(
                              label: 'Email ID',
                              value: inst.email,
                            ),
                            _CredentialLine(
                              label: 'Phone',
                              value: inst.contactPhone,
                            ),
                            _PasswordLine(
                              password: inst.password,
                              revealed: revealed,
                              onToggleReveal: () => setState(() {
                                if (revealed) {
                                  _revealedPasswords.remove(inst.id);
                                } else {
                                  _revealedPasswords.add(inst.id);
                                }
                              }),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(scheme: 'tel', path: inst.contactPhone),
                                    'Call Institution',
                                  ),
                                  icon: const Icon(Icons.call_rounded, size: 15),
                                  label: const Text('Call'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _launchContact(
                                    Uri(scheme: 'sms', path: inst.contactPhone),
                                    'Message Institution',
                                  ),
                                  icon: const Icon(Icons.sms_outlined, size: 15),
                                  label: const Text('Message'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showEditInstitutionSheet(
                                    context,
                                    inst,
                                  ),
                                  icon: const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text('Edit Details'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => showChangeAdminPasswordSheet(
                                    context: context,
                                    accountLabel: inst.name,
                                    accountEmail: inst.email,
                                    onPasswordSaved: (newPass) => ref
                                        .read(admissionsProvider.notifier)
                                        .updateInstitutionPassword(
                                          byRole: AdminRole.superAdmin,
                                          institutionId: inst.id,
                                          newPassword: newPass,
                                        ),
                                  ),
                                  icon: const Icon(Icons.lock_reset_rounded, size: 15),
                                  label: const Text('Change Password'),
                                ),
                                FilledButton.tonalIcon(
                                  onPressed: () {
                                    final nextActive = !inst.isActive;
                                    final messenger = ScaffoldMessenger.maybeOf(context);
                                    ref
                                        .read(admissionsProvider.notifier)
                                        .toggleInstitutionAccess(
                                          byRole: AdminRole.superAdmin,
                                          institutionId: inst.id,
                                          isActive: nextActive,
                                          onPersistError: (err) {
                                            messenger
                                              ?..clearSnackBars()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text('Failed to update access: $err'),
                                                  backgroundColor: AppColors.statusDenied,
                                                ),
                                              );
                                          },
                                        );
                                    messenger
                                      ?..clearSnackBars()
                                      ..showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            nextActive
                                                ? 'Enabled access for ${inst.name}'
                                                : 'Disabled access for ${inst.name}',
                                          ),
                                          backgroundColor: nextActive
                                              ? AppColors.statusCompleted
                                              : AppColors.statusDenied,
                                        ),
                                      );
                                  },
                                  icon: Icon(
                                    inst.isActive
                                        ? Icons.block_rounded
                                        : Icons.check_circle_outline_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    inst.isActive
                                        ? 'Disable Access'
                                        : 'Enable Access',
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      showDeleteInstitutionConfirmDialog(
                                    context: context,
                                    ref: ref,
                                    institution: inst,
                                  ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('Delete'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.statusDenied,
                                    side: const BorderSide(
                                      color: AppColors.statusDenied,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CredentialLine extends StatelessWidget {
  final String label;
  final String value;

  const _CredentialLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: AppTypography.medium(size: 12.5, color: secondaryText),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTypography.semiBold(size: 13, color: primaryText),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasswordLine extends StatelessWidget {
  final String password;
  final bool revealed;
  final VoidCallback onToggleReveal;

  const _PasswordLine({
    required this.password,
    required this.revealed,
    required this.onToggleReveal,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(
            'Password',
            style: AppTypography.medium(size: 12.5, color: secondaryText),
          ),
        ),
        Expanded(
          child: Text(
            revealed
                ? (password.isEmpty
                    ? 'Protected in Supabase Auth (use Reset)'
                    : password)
                : '••••••••',
            style: AppTypography.semiBold(size: 13, color: primaryText),
          ),
        ),
        IconButton(
          onPressed: onToggleReveal,
          iconSize: 18,
          visualDensity: VisualDensity.compact,
          tooltip: revealed ? 'Hide Password' : 'Show Password',
          icon: Icon(
            revealed
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
        ),
      ],
    );
  }
}
