import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/data/india_locations.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/soft_card.dart';

/// Shared Add / Edit Admission form. Supports editing existing records without any delete/remove access.
class AddAdmissionScreen extends ConsumerStatefulWidget {
  final VoidCallback onSavedGoToRecords;
  final VoidCallback? onSavedGoToDashboard;
  final AdmissionRecord? existingRecord;

  const AddAdmissionScreen({
    super.key,
    required this.onSavedGoToRecords,
    this.onSavedGoToDashboard,
    this.existingRecord,
  });

  @override
  ConsumerState<AddAdmissionScreen> createState() => _AddAdmissionScreenState();
}

class _AddAdmissionScreenState extends ConsumerState<AddAdmissionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _stateCtrl = TextEditingController(text: 'Kerala');
  final _districtCtrl = TextEditingController(text: 'Kozhikode');
  final _placeCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _editNoteCtrl = TextEditingController();

  EducationCategory _selectedCategory = EducationCategory.ug;
  String? _selectedCourseName;
  InstitutionItem? _selectedInstitution;
  String? _pinLookupBanner;
  bool _saving = false;

  bool get _isEditing => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    final rec = widget.existingRecord;
    if (rec != null) {
      _nameCtrl.text = rec.studentName;
      _stateCtrl.text = rec.state;
      _districtCtrl.text = rec.district;
      _placeCtrl.text = rec.place;
      _pinCtrl.text = rec.pinCode;
      _phoneCtrl.text = rec.phoneNumber;
      _selectedCategory = rec.educationCategory;
      _selectedCourseName = rec.courseName;
      final institutions = ref.read(admissionsProvider).institutions;
      _selectedInstitution = institutions.cast<InstitutionItem?>().firstWhere(
            (i) => i?.id == rec.institutionId,
            orElse: () =>
                institutions.isNotEmpty ? institutions.first : null,
          );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _stateCtrl.dispose();
    _districtCtrl.dispose();
    _placeCtrl.dispose();
    _pinCtrl.dispose();
    _phoneCtrl.dispose();
    _editNoteCtrl.dispose();
    super.dispose();
  }

  void _onPinChanged(String value) {
    final res = lookupIndianPin(value);
    if (res == null) {
      if (_pinLookupBanner != null) {
        setState(() => _pinLookupBanner = null);
      }
      return;
    }

    setState(() {
      _stateCtrl.text = res.state;
      if (res.district.isNotEmpty) {
        _districtCtrl.text = res.district;
      } else {
        _districtCtrl.clear();
      }
      if (res.place.isNotEmpty && _placeCtrl.text.trim().isEmpty) {
        _placeCtrl.text = res.place;
      }
      _pinLookupBanner = res.district.isNotEmpty
          ? 'PIN matched: ${res.district}, ${res.state}'
          : 'PIN matched state: ${res.state} — enter or select District';
    });
  }

  Future<void> _pickSearchableString({
    required String title,
    required List<String> options,
    required String? current,
    required void Function(String) onSelected,
  }) async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _SearchablePickerSheet(
        title: title,
        items: options,
        selected: current,
      ),
    );
    if (chosen != null) {
      onSelected(chosen);
    }
  }

  Future<void> _pickInstitution(AdmissionsState stateData) async {
    final chosen = await showModalBottomSheet<InstitutionItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _InstitutionPickerSheet(
        institutions: stateData.institutions.where((i) => i.isActive).toList(),
        selected: _selectedInstitution,
      ),
    );
    if (chosen != null) {
      final instCategories = stateData.categoriesForInstitution(chosen.id);
      final nextCategory = instCategories.isNotEmpty
          ? (instCategories.contains(_selectedCategory)
              ? _selectedCategory
              : instCategories.first)
          : _selectedCategory;
      final nextCourses = stateData.coursesForInstitution(
        chosen.id,
        category: nextCategory,
      );
      setState(() {
        _selectedInstitution = chosen;
        _selectedCategory = nextCategory;
        _selectedCourseName = nextCourses.isNotEmpty ? nextCourses.first.name : null;
      });
    }
  }

  Future<void> _saveForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final stateName = _stateCtrl.text.trim();
    final districtName = _districtCtrl.text.trim();
    if (stateName.isEmpty || districtName.isEmpty) {
      _showError('Please enter State and District.');
      return;
    }

    final stateData = ref.read(admissionsProvider);
    final activeInstitutions = stateData.institutions.where((i) => i.isActive).toList();
    if (activeInstitutions.isEmpty) {
      _showError('No active institutions available. Contact Super Admin first.');
      return;
    }
    final institution = _selectedInstitution ?? activeInstitutions.first;
    final instCategories = stateData.categoriesForInstitution(institution.id);
    final activeCategory = instCategories.isNotEmpty && !instCategories.contains(_selectedCategory)
        ? instCategories.first
        : _selectedCategory;
    final categoryCourses = stateData
        .coursesForInstitution(institution.id, category: activeCategory)
        .map((c) => c.name)
        .toList();
    if (categoryCourses.isEmpty) {
      _showError(
        'No courses added yet for ${institution.name}. Its Institution Admin must add courses first.',
      );
      return;
    }
    final courseName = categoryCourses.contains(_selectedCourseName)
        ? _selectedCourseName!
        : categoryCourses.first;

    if (!_isEditing &&
        !stateData.isCourseOpenForEnquiries(
          institutionId: institution.id,
          courseName: courseName,
        )) {
      _showError(
        'Enquiries stopped: Seats are full for $courseName at ${institution.shortCode}.',
      );
      return;
    }

    final notifier = ref.read(admissionsProvider.notifier);
    if (notifier.hasDuplicate(
      phone: _phoneCtrl.text,
      courseName: courseName,
      excludeAdmissionId: widget.existingRecord?.admissionId,
    )) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Possible Duplicate Entry'),
          content: Text(
            'An admission enquiry with phone ${_phoneCtrl.text.trim()} for $courseName already exists. Save anyway?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save Anyway')),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() => _saving = true);
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;

    final session = ref.read(authSessionProvider);
    if (_isEditing) {
      if (!widget.existingRecord!.canBeEditedBy(session?.role)) {
        _showError('Completed admissions can only be edited by Super Admin.');
        return;
      }
      final updated = notifier.updateAdmission(
        admissionId: widget.existingRecord!.admissionId,
        studentName: _nameCtrl.text,
        stateName: stateName,
        district: districtName,
        place: _placeCtrl.text,
        pinCode: _pinCtrl.text,
        phoneNumber: _phoneCtrl.text,
        educationCategory: _selectedCategory,
        courseName: courseName,
        institution: institution,
        editedByRole: session?.role,
        editedByName: session?.displayName ?? 'Amina Farooq',
        editNote: _editNoteCtrl.text,
      );

      setState(() => _saving = false);
      if (!mounted) return;
      if (updated != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated ${updated.admissionId} (${updated.studentName})'),
            backgroundColor: AppColors.statusCompleted,
          ),
        );
      }
      widget.onSavedGoToRecords();
      return;
    }

    final created = notifier.addAdmission(
      studentName: _nameCtrl.text,
      stateName: stateName,
      district: districtName,
      place: _placeCtrl.text,
      pinCode: _pinCtrl.text,
      phoneNumber: _phoneCtrl.text,
      educationCategory: _selectedCategory,
      courseName: courseName,
      institution: institution,
      handledById: session?.email ?? 'adm-2',
      handledByName: session?.displayName ?? 'Amina Farooq',
    );

    setState(() {
      _saving = false;
      _nameCtrl.clear();
      _placeCtrl.clear();
      _pinCtrl.clear();
      _phoneCtrl.clear();
      _pinLookupBanner = null;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${created.admissionId} (${created.studentName})'),
        backgroundColor: AppColors.statusCompleted,
        action: SnackBarAction(
          label: 'View Records',
          textColor: Colors.white,
          onPressed: widget.onSavedGoToRecords,
        ),
      ),
    );
    (widget.onSavedGoToDashboard ?? widget.onSavedGoToRecords)();
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.statusDenied),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admissionsState = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final isLockedForRole =
        _isEditing && !widget.existingRecord!.canBeEditedBy(session?.role);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final statesList = kIndiaStatesAndDistricts.keys.toList()..sort();
    final matchedStateKey = kIndiaStatesAndDistricts.keys.cast<String?>().firstWhere(
          (k) => k?.toLowerCase() == _stateCtrl.text.trim().toLowerCase(),
          orElse: () => null,
        );
    final districtsList = matchedStateKey != null
        ? (kIndiaStatesAndDistricts[matchedStateKey] ?? <String>[])
        : <String>[];
    final activeInstitutions =
        admissionsState.institutions.where((i) => i.isActive).toList();
    if (activeInstitutions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SoftCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.apartment_rounded,
                  size: 40,
                  color: AppColors.royalBlue,
                ),
                const SizedBox(height: 12),
                Text(
                  'No Institutions Added Yet',
                  style: AppTypography.bold(size: 17, color: primaryText),
                ),
                const SizedBox(height: 6),
                Text(
                  'Super Admin needs to register at least one active institution before new admissions can be entered.',
                  textAlign: TextAlign.center,
                  style: AppTypography.regular(size: 13, color: secondaryText),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final activeInstitution = _selectedInstitution ?? activeInstitutions.first;
    final availableCategories = admissionsState.categoriesForInstitution(activeInstitution.id);
    final displayedCategories =
        availableCategories.isNotEmpty ? availableCategories : EducationCategory.values;
    final activeCategory = displayedCategories.contains(_selectedCategory)
        ? _selectedCategory
        : displayedCategories.first;
    final categoryCourseItems = admissionsState.coursesForInstitution(
      activeInstitution.id,
      category: activeCategory,
    );
    final categoryCourses = categoryCourseItems.map((c) => c.name).toList();
    final activeCourse = categoryCourses.contains(_selectedCourseName)
        ? _selectedCourseName!
        : (categoryCourses.isNotEmpty ? categoryCourses.first : '');
    final isSelectedCourseClosed = !_isEditing &&
        activeCourse.isNotEmpty &&
        !admissionsState.isCourseOpenForEnquiries(
          institutionId: activeInstitution.id,
          courseName: activeCourse,
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isEditing
                      ? 'Edit Application (${widget.existingRecord!.admissionId})'
                      : 'New Admission Entry',
                  style: AppTypography.bold(size: 22, color: primaryText),
                ),
                const SizedBox(height: 4),
                Text(
                  _isEditing
                      ? 'Update student, location, course, or institution details.'
                      : 'Register student enquiry and assign directly to an MKC institution.',
                  style: AppTypography.regular(size: 13, color: secondaryText),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: AppColors.royalBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.royalBlue.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: AppColors.royalBlue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isLockedForRole
                                ? 'Locked: Completed admissions can only be edited by Super Admin.'
                                : 'Edit-only mode: changes are logged to history. Applications cannot be deleted or removed.',
                            style: AppTypography.medium(
                              size: 12,
                              color: isLockedForRole
                                  ? AppColors.statusDenied
                                  : AppColors.royalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),

                // Section 1: Student & Location
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '1. Student & Location Details',
                        style: AppTypography.semiBold(size: 15, color: AppColors.royalBlue),
                      ),
                      const SizedBox(height: 16),
                      AppTextField(
                        label: 'Student Name *',
                        hint: 'Enter full student name',
                        controller: _nameCtrl,
                        prefixIcon: Icons.person_outline_rounded,
                        validator: (v) =>
                            v == null || v.trim().length < 2 ? 'Enter student name' : null,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Phone Number (India) *',
                        hint: '+91 98765 43210',
                        controller: _phoneCtrl,
                        prefixIcon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (v) {
                          final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                          final local = digits.length == 12 && digits.startsWith('91')
                              ? digits.substring(2)
                              : digits;
                          if (!RegExp(r'^[6-9]\d{9}$').hasMatch(local)) {
                            return 'Enter a valid 10-digit Indian mobile number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // PIN Code with auto-lookup
                      Text('PIN Code *', style: AppTypography.medium(size: 13, color: primaryText)),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _pinCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        onChanged: _onPinChanged,
                        validator: (v) {
                          if (v == null || !RegExp(r'^\d{6}$').hasMatch(v.trim())) {
                            return 'Enter a valid 6-digit PIN code';
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '673586 (auto-fills location when known)',
                          prefixIcon: const Icon(Icons.pin_drop_outlined, size: 20),
                        ),
                      ),
                      if (_pinLookupBanner != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _pinLookupBanner!,
                          style: AppTypography.medium(
                            size: 12,
                            color: AppColors.statusCompleted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Editable + searchable State & District inputs
                      AppTextField(
                        label: 'State / Union Territory *',
                        hint: 'Enter or select state',
                        controller: _stateCtrl,
                        prefixIcon: Icons.map_outlined,
                        validator: (v) => v == null || v.trim().length < 2
                            ? 'Enter State / UT'
                            : null,
                        suffixIcon: IconButton(
                          tooltip: 'Choose State from list',
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                          onPressed: () => _pickSearchableString(
                            title: 'Select State / UT',
                            options: statesList,
                            current: _stateCtrl.text.trim(),
                            onSelected: (st) {
                              setState(() {
                                _stateCtrl.text = st;
                                final dists =
                                    kIndiaStatesAndDistricts[st] ?? <String>[];
                                if (dists.isNotEmpty) {
                                  _districtCtrl.text = dists.first;
                                }
                              });
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'District *',
                        hint: 'Enter or select district',
                        controller: _districtCtrl,
                        prefixIcon: Icons.location_city_outlined,
                        validator: (v) => v == null || v.trim().length < 2
                            ? 'Enter District'
                            : null,
                        suffixIcon: districtsList.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Choose District from list',
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                ),
                                onPressed: () => _pickSearchableString(
                                  title:
                                      'Select District (${matchedStateKey ?? _stateCtrl.text.trim()})',
                                  options: districtsList,
                                  current: _districtCtrl.text.trim(),
                                  onSelected: (d) =>
                                      setState(() => _districtCtrl.text = d),
                                ),
                              ),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Place / Town *',
                        hint: 'e.g. Kaithapoyil',
                        controller: _placeCtrl,
                        prefixIcon: Icons.place_outlined,
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Place is required' : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Section 2: Institution (Super Admin) & Particular Institution's Courses (Institution Admin)
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '2. Institution & Program Assignment',
                        style: AppTypography.semiBold(size: 15, color: AppColors.royalBlue),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Institution Name *',
                        style: AppTypography.medium(size: 13, color: primaryText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Managed by Super Admin',
                        style: AppTypography.regular(size: 11.5, color: secondaryText),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _pickInstitution(admissionsState),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkInputFill : AppColors.lightInputFill,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: activeInstitution.crestColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  activeInstitution.shortCode,
                                  style: AppTypography.bold(
                                    size: 11,
                                    color: activeInstitution.crestColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  activeInstitution.name,
                                  style: AppTypography.medium(size: 14, color: primaryText),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.search_rounded, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Education Category *',
                        style: AppTypography.medium(size: 13, color: primaryText),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<EducationCategory>(
                        key: ValueKey('cat-${activeInstitution.id}-${activeCategory.name}'),
                        initialValue: activeCategory,
                        items: displayedCategories
                            .map(
                              (cat) => DropdownMenuItem(
                                value: cat,
                                child: Text(cat.label),
                              ),
                            )
                            .toList(),
                        onChanged: (cat) {
                          if (cat == null) return;
                          final nextCourses = admissionsState.coursesForInstitution(
                            activeInstitution.id,
                            category: cat,
                          );
                          setState(() {
                            _selectedCategory = cat;
                            _selectedCourseName =
                                nextCourses.isNotEmpty ? nextCourses.first.name : null;
                          });
                        },
                      ),
                      const SizedBox(height: 14),
                      Text('Course *', style: AppTypography.medium(size: 13, color: primaryText)),
                      const SizedBox(height: 2),
                      Text(
                        'Courses added by ${activeInstitution.shortCode} Institution Admin',
                        style: AppTypography.regular(size: 11.5, color: secondaryText),
                      ),
                      const SizedBox(height: 8),
                      if (categoryCourses.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.statusProcessingSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'No courses have been added for ${activeInstitution.name} under ${activeCategory.label} yet.',
                            style: AppTypography.medium(
                              size: 12.5,
                              color: AppColors.admissionYellowDark,
                            ),
                          ),
                        )
                      else ...[
                        DropdownButtonFormField<String>(
                          key: ValueKey(
                            'course-${activeInstitution.id}-${activeCategory.name}-$activeCourse',
                          ),
                          initialValue: activeCourse,
                          isExpanded: true,
                          items: categoryCourseItems
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c.name,
                                  child: Text(
                                    c.enquiriesOpen
                                        ? c.name
                                        : '${c.name} (Seats Full • Stopped)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) => setState(() => _selectedCourseName = val),
                        ),
                        if (isSelectedCourseClosed) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.statusDeniedSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Seats Full: Enquiries for $activeCourse at ${activeInstitution.shortCode} are currently stopped.',
                              style: AppTypography.semiBold(
                                size: 12,
                                color: AppColors.statusDenied,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 16),
                  SoftCard(
                    child: AppTextField(
                      label: 'Update Note (Optional)',
                      hint: 'Reason for updating details (saved in timeline)',
                      controller: _editNoteCtrl,
                      prefixIcon: Icons.edit_note_rounded,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                PrimaryButton(
                  label: isSelectedCourseClosed
                      ? 'Enquiries Stopped (Seats Full)'
                      : _isEditing
                          ? (isLockedForRole ? 'Super Admin Only' : 'Save Changes')
                          : 'Save Admission',
                  loading: _saving,
                  icon: (isLockedForRole || isSelectedCourseClosed)
                      ? Icons.lock_outline_rounded
                      : Icons.check_rounded,
                  onPressed: (isLockedForRole || isSelectedCourseClosed) ? null : _saveForm,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Standalone screen for editing an existing admission record without delete/remove access.
class EditAdmissionScreen extends StatelessWidget {
  final AdmissionRecord record;

  const EditAdmissionScreen({super.key, required this.record});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Edit ${record.admissionId}'),
      ),
      body: SafeArea(
        child: AddAdmissionScreen(
          existingRecord: record,
          onSavedGoToRecords: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}

class _SearchablePickerSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final String? selected;

  const _SearchablePickerSheet({
    required this.title,
    required this.items,
    required this.selected,
  });

  @override
  State<_SearchablePickerSheet> createState() => _SearchablePickerSheetState();
}

class _SearchablePickerSheetState extends State<_SearchablePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = widget.items
        .where((item) => item.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      minChildSize: 0.45,
      builder: (_, scrollCtrl) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 14),
            Text(widget.title, style: AppTypography.bold(size: 17)),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: filtered.length,
                itemBuilder: (_, idx) {
                  final item = filtered[idx];
                  final isSelected = item == widget.selected;
                  return ListTile(
                    title: Text(item, style: AppTypography.medium(size: 14)),
                    trailing: isSelected
                        ? const Icon(Icons.check_circle_rounded, color: AppColors.royalBlue)
                        : null,
                    onTap: () => Navigator.of(context).pop(item),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstitutionPickerSheet extends StatefulWidget {
  final List<InstitutionItem> institutions;
  final InstitutionItem? selected;

  const _InstitutionPickerSheet({
    required this.institutions,
    required this.selected,
  });

  @override
  State<_InstitutionPickerSheet> createState() => _InstitutionPickerSheetState();
}

class _InstitutionPickerSheetState extends State<_InstitutionPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = widget.institutions
        .where((i) =>
            i.name.toLowerCase().contains(_query.trim().toLowerCase()) ||
            i.shortCode.toLowerCase().contains(_query.trim().toLowerCase()))
        .toList();

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.65,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 14),
          Text('Select Institution', style: AppTypography.bold(size: 17)),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Search MKC institutions...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final inst = filtered[idx];
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: inst.crestColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      inst.shortCode,
                      style: AppTypography.bold(size: 11, color: inst.crestColor),
                    ),
                  ),
                  title: Text(inst.name, style: AppTypography.medium(size: 14)),
                  subtitle: Text(inst.contactPhone, style: AppTypography.regular(size: 12)),
                  trailing: widget.selected?.id == inst.id
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.royalBlue)
                      : null,
                  onTap: () => Navigator.of(context).pop(inst),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
