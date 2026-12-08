import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/status_badge.dart';

/// Opens a modal bottom sheet allowing an Institution Admin (or Super Admin) to
/// approve/complete, keep processing, or deny an assigned admission application.
Future<void> showStatusDecisionSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AdmissionRecord record,
  required AdminRole? actorRole,
  required String? actorInstitutionId,
  required String actorName,
}) async {
  final isLocked = record.status == AdmissionStatus.completed &&
      actorRole != AdminRole.superAdmin;
  if (isLocked) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Completed admissions are locked. Only Super Admin can edit them.'),
      ),
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StatusDecisionSheetBody(
      hostContext: context,
      ref: ref,
      record: record,
      actorRole: actorRole,
      actorInstitutionId: actorInstitutionId,
      actorName: actorName,
    ),
  );
}

class _StatusDecisionSheetBody extends StatefulWidget {
  final BuildContext hostContext;
  final WidgetRef ref;
  final AdmissionRecord record;
  final AdminRole? actorRole;
  final String? actorInstitutionId;
  final String actorName;

  const _StatusDecisionSheetBody({
    required this.hostContext,
    required this.ref,
    required this.record,
    required this.actorRole,
    required this.actorInstitutionId,
    required this.actorName,
  });

  @override
  State<_StatusDecisionSheetBody> createState() =>
      _StatusDecisionSheetBodyState();
}

class _StatusDecisionSheetBodyState extends State<_StatusDecisionSheetBody> {
  late AdmissionStatus _selected;
  final _notesCtrl = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selected = widget.record.status == AdmissionStatus.processing
        ? AdmissionStatus.completed
        : widget.record.status;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Update Admission Status',
                      style: AppTypography.bold(size: 18, color: primaryText),
                    ),
                  ),
                  StatusBadge(status: widget.record.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.record.studentName} (${widget.record.admissionId}) • ${widget.record.courseName}',
                style: AppTypography.medium(size: 12.5, color: secondaryText),
              ),
              const SizedBox(height: 16),
              Text(
                'Decision',
                style: AppTypography.semiBold(size: 13.5, color: primaryText),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _DecisionChip(
                    label: 'Completed',
                    icon: Icons.check_circle_outline_rounded,
                    color: AppColors.statusCompleted,
                    selected: _selected == AdmissionStatus.completed,
                    onTap: () => setState(() {
                      _selected = AdmissionStatus.completed;
                      _errorText = null;
                    }),
                  ),
                  _DecisionChip(
                    label: 'Processing',
                    icon: Icons.hourglass_bottom_rounded,
                    color: AppColors.statusProcessing,
                    selected: _selected == AdmissionStatus.processing,
                    onTap: () => setState(() {
                      _selected = AdmissionStatus.processing;
                      _errorText = null;
                    }),
                  ),
                  _DecisionChip(
                    label: 'Denied',
                    icon: Icons.cancel_outlined,
                    color: AppColors.statusDenied,
                    selected: _selected == AdmissionStatus.denied,
                    onTap: () => setState(() {
                      _selected = AdmissionStatus.denied;
                      _errorText = null;
                    }),
                  ),
                ],
              ),
              if (_selected == AdmissionStatus.processing) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.statusProcessing.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_repeat_rounded,
                        size: 16,
                        color: AppColors.admissionYellowDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Please comment the processing reason. Both Institution and Admission Admin receive daily reminders to comment until resolved.',
                          style: AppTypography.medium(
                            size: 11.5,
                            color: AppColors.admissionYellowDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_selected == AdmissionStatus.completed &&
                  widget.actorRole != AdminRole.superAdmin) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppColors.statusProcessing.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: AppColors.admissionYellowDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Once marked Completed, only Super Admin can edit or reopen this application.',
                          style: AppTypography.medium(
                            size: 11.5,
                            color: AppColors.admissionYellowDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                decoration: InputDecoration(
                  labelText: _selected == AdmissionStatus.processing
                      ? 'Processing Reason / Comment *'
                      : _selected == AdmissionStatus.denied
                          ? 'Reason / Remarks *'
                          : 'Review Remarks (Optional)',
                  hintText: _selected == AdmissionStatus.completed
                      ? 'e.g. Verified original certificates & seat confirmed'
                      : _selected == AdmissionStatus.denied
                          ? 'e.g. Eligibility criteria not met'
                          : 'e.g. Waiting for original transfer certificate verification',
                  errorText: _errorText,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final trimmedNotes = _notesCtrl.text.trim();
                    if (_selected == AdmissionStatus.processing && trimmedNotes.isEmpty) {
                      setState(
                        () => _errorText =
                            'Please comment the reason why this admission is processing.',
                      );
                      return;
                    }
                    if (_selected == AdmissionStatus.denied && trimmedNotes.isEmpty) {
                      setState(
                        () => _errorText = 'Please enter a reason when denying an admission.',
                      );
                      return;
                    }
                    final updated = widget.ref
                        .read(admissionsProvider.notifier)
                        .updateAdmissionStatus(
                          admissionId: widget.record.admissionId,
                          newStatus: _selected,
                          byRole: widget.actorRole,
                          actorInstitutionId: widget.actorInstitutionId,
                          changedByName: widget.actorName,
                          notes: _notesCtrl.text,
                        );
                    Navigator.pop(context);
                    if (updated != null && widget.hostContext.mounted) {
                      ScaffoldMessenger.of(widget.hostContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${updated.admissionId} marked as ${_selected.name[0].toUpperCase()}${_selected.name.substring(1)}',
                          ),
                          backgroundColor: _selected == AdmissionStatus.denied
                              ? AppColors.statusDenied
                              : _selected == AdmissionStatus.processing
                                  ? AppColors.statusProcessing
                                  : AppColors.statusCompleted,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Confirm Status Update'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DecisionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _DecisionChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? Colors.white : color,
      ),
      label: Text(
        label,
        style: AppTypography.semiBold(
          size: 12.5,
          color: selected ? Colors.white : color,
        ),
      ),
      selected: selected,
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.09),
      side: BorderSide(color: color.withValues(alpha: selected ? 1.0 : 0.35)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      showCheckmark: false,
      onSelected: (_) => onTap(),
    );
  }
}
