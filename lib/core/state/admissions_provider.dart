import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/seed_data.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import '../services/supabase_service.dart';
import '../theme/app_colors.dart';
import '../widgets/status_badge.dart';
import 'auth_provider.dart';

class AdmissionsState {
  final List<AdmissionRecord> records;
  final List<FollowUpItem> followUps;
  final List<CourseItem> courses;
  final List<InstitutionItem> institutions;
  final List<AdmissionAdminAccount> admissionAdmins;
  final List<SuperAdminAccount> superAdmins;

  const AdmissionsState({
    required this.records,
    required this.followUps,
    required this.courses,
    required this.institutions,
    this.admissionAdmins = const [],
    this.superAdmins = const [],
  });

  List<AdmissionRecord> recordsVisibleTo(AdminRole? role) {
    if (role == AdminRole.superAdmin) return records;
    return records.where((r) => r.isVisibleTo(role)).toList();
  }

  /// Processing admissions where [role] still owes a daily reason comment for [date] (defaults to today).
  List<AdmissionRecord> dailyProcessingCommentsDueFor({
    required AdminRole role,
    String? institutionId,
    DateTime? date,
  }) {
    final targetDate = date ?? DateTime.now();
    return recordsVisibleTo(role).where((r) {
      if (role == AdminRole.institutionAdmin &&
          institutionId != null &&
          r.institutionId != institutionId) {
        return false;
      }
      return r.isDailyCommentDueForRole(role, targetDate);
    }).toList();
  }

  List<CourseItem> coursesForInstitution(
    String institutionId, {
    EducationCategory? category,
  }) {
    return courses.where((c) {
      if (c.institutionId != institutionId) return false;
      if (category != null && c.category != category) return false;
      return true;
    }).toList();
  }

  List<EducationCategory> categoriesForInstitution(String institutionId) {
    final cats = coursesForInstitution(institutionId).map((c) => c.category).toSet();
    return EducationCategory.values.where(cats.contains).toList();
  }

  /// Checks whether [courseName] under [institutionId] is accepting enquiries (not marked seat-full).
  bool isCourseOpenForEnquiries({
    required String institutionId,
    required String courseName,
  }) {
    final match = courses.cast<CourseItem?>().firstWhere(
          (c) => c?.institutionId == institutionId && c?.name == courseName,
          orElse: () => null,
        );
    return match?.enquiriesOpen ?? true;
  }

  /// Resolves the live registered phone number for the institution on [rec].
  String resolveInstitutionPhone(AdmissionRecord rec) {
    final instMatch = institutions.cast<InstitutionItem?>().firstWhere(
          (i) => i?.id == rec.institutionId,
          orElse: () => null,
        );
    return instMatch?.contactPhone ?? rec.institutionPhone;
  }

  /// Resolves the registered phone number for the Admission Admin who handled [rec].
  String resolveAdmissionAdminPhone(AdmissionRecord rec) {
    final match = admissionAdmins.cast<AdmissionAdminAccount?>().firstWhere(
          (a) =>
              a?.id == rec.handledById ||
              a?.email.toLowerCase() == rec.handledById.toLowerCase() ||
              a?.name.trim().toLowerCase() ==
                  rec.handledByName.trim().toLowerCase(),
          orElse: () => null,
        );
    if (match != null && match.phoneNumber.trim().isNotEmpty) {
      return match.phoneNumber;
    }
    return admissionAdmins.isNotEmpty ? admissionAdmins.first.phoneNumber : '';
  }

  AdmissionsState copyWith({
    List<AdmissionRecord>? records,
    List<FollowUpItem>? followUps,
    List<CourseItem>? courses,
    List<InstitutionItem>? institutions,
    List<AdmissionAdminAccount>? admissionAdmins,
    List<SuperAdminAccount>? superAdmins,
  }) {
    return AdmissionsState(
      records: records ?? this.records,
      followUps: followUps ?? this.followUps,
      courses: courses ?? this.courses,
      institutions: institutions ?? this.institutions,
      admissionAdmins: admissionAdmins ?? this.admissionAdmins,
      superAdmins: superAdmins ?? this.superAdmins,
    );
  }
}

class AdmissionsNotifier extends Notifier<AdmissionsState> {
  RealtimeChannel? _realtimeChannel;
  Timer? _syncDebounce;
  bool _syncInFlight = false;
  AdminRole? _activeSyncRole;

  @override
  AdmissionsState build() {
    ref.onDispose(() {
      _syncDebounce?.cancel();
      unawaited(MkcSupabaseService.unsubscribeChannel(_realtimeChannel));
      _realtimeChannel = null;
    });
    if (MkcSupabaseService.isEnabled) {
      return const AdmissionsState(
        records: [],
        followUps: [],
        courses: [],
        institutions: [],
        admissionAdmins: [],
        superAdmins: [
          SuperAdminAccount(
            id: 'super-1',
            name: 'MKC Super Admin',
            email: 'admission@markazknowledgecity.com',
            phoneNumber: '+91 98470 90001',
            password: '',
          ),
        ],
      );
    }
    return AdmissionsState(
      records: buildSeedAdmissions(),
      followUps: buildSeedFollowUps(),
      courses: kSeedCourses,
      institutions: kSeedInstitutions,
      admissionAdmins: kSeedAdmissionAdmins,
      superAdmins: kSeedSuperAdmins,
    );
  }

  /// Loads public institution directory before authentication so the portal login dropdown stays live.
  Future<void> fetchPublicInstitutionsFromSupabase() async {
    if (!MkcSupabaseService.isEnabled) return;
    try {
      final institutions = await MkcSupabaseService.fetchPublicInstitutions();
      state = state.copyWith(institutions: institutions);
    } catch (e) {
      debugPrint('Supabase public institutions fetch error: $e');
    }
  }

  /// Fetches the live Supabase Postgres snapshot scoped to [role] via Row Level Security.
  Future<void> syncFromSupabase({AdminRole? role}) async {
    if (!MkcSupabaseService.isEnabled) return;
    final targetRole = role ?? _activeSyncRole;
    if (role != null) _activeSyncRole = role;
    if (_syncInFlight) return;
    _syncInFlight = true;
    try {
      final snapshot = await MkcSupabaseService.fetchFullSnapshot(
        role: targetRole,
      );
      state = state.copyWith(
        institutions: snapshot.institutions,
        admissionAdmins: snapshot.admissionAdmins,
        superAdmins: snapshot.superAdmins,
        courses: snapshot.courses,
        records: snapshot.records,
        followUps: snapshot.followUps,
      );
      _enforceActiveSessionAccess(snapshot);
    } catch (e) {
      debugPrint('Supabase portal sync error: $e');
    } finally {
      _syncInFlight = false;
    }
  }

  void _enforceActiveSessionAccess(SupabasePortalSnapshot snapshot) {
    final session = ref.read(authSessionProvider);
    if (session == null) return;
    final emailLower = session.email.trim().toLowerCase();

    switch (session.role) {
      case AdminRole.institutionAdmin:
        final instId = session.institution?.id;
        final inst = snapshot.institutions
            .cast<InstitutionItem?>()
            .firstWhere((i) => i?.id == instId, orElse: () => null);
        if (inst == null || !inst.isActive) {
          ref.read(authSessionProvider.notifier).signOut(
                revokedReason: inst == null
                    ? 'Your institution account has been removed by Super Admin.'
                    : 'Access for ${inst.shortCode} has been disabled by Super Admin.',
              );
        }
      case AdminRole.admissionAdmin:
        final adm = snapshot.admissionAdmins
            .cast<AdmissionAdminAccount?>()
            .firstWhere(
              (a) => a?.email.toLowerCase() == emailLower,
              orElse: () => null,
            );
        if (adm == null || !adm.isActive) {
          ref.read(authSessionProvider.notifier).signOut(
                revokedReason: adm == null
                    ? 'Your Admission Admin account has been removed by Super Admin.'
                    : 'Your Admission Admin access has been disabled by Super Admin.',
              );
        }
      case AdminRole.superAdmin:
        final sup = snapshot.superAdmins
            .cast<SuperAdminAccount?>()
            .firstWhere(
              (s) => s?.email.toLowerCase() == emailLower,
              orElse: () => null,
            );
        if (sup == null || !sup.isActive) {
          ref.read(authSessionProvider.notifier).signOut(
                revokedReason:
                    'Your Super Admin access has been disabled or removed.',
              );
        }
    }
  }

  void startRealtimeSync(AdminRole role) {
    _activeSyncRole = role;
    if (!MkcSupabaseService.isEnabled || _realtimeChannel != null) return;
    _realtimeChannel = MkcSupabaseService.subscribeToPortalChanges(() {
      _syncDebounce?.cancel();
      _syncDebounce = Timer(const Duration(milliseconds: 450), () {
        unawaited(syncFromSupabase(role: _activeSyncRole));
      });
    });
  }

  void stopRealtimeSync() {
    _activeSyncRole = null;
    _syncDebounce?.cancel();
    final channel = _realtimeChannel;
    _realtimeChannel = null;
    unawaited(MkcSupabaseService.unsubscribeChannel(channel));
  }

  void _runPersist(Future<void> Function() task) {
    if (!MkcSupabaseService.isEnabled) return;
    unawaited(
      task().catchError((Object e) {
        debugPrint('Supabase persistence warning: $e');
      }),
    );
  }

  String _generateNextAdmissionId() {
    final year = DateTime.now().year;
    final nums = state.records
        .map((r) {
          final parts = r.admissionId.split('-');
          return parts.length == 3 ? int.tryParse(parts[2]) ?? 0 : 0;
        })
        .toList();
    final nextSeq = (nums.isEmpty ? 1042 : nums.reduce((a, b) => a > b ? a : b)) + 1;
    return 'MKC-$year-${nextSeq.toString().padLeft(5, '0')}';
  }

  bool hasDuplicate({
    required String phone,
    required String courseName,
    String? excludeAdmissionId,
  }) {
    final normPhone = phone.replaceAll(RegExp(r'\D'), '');
    if (normPhone.length < 10) return false;
    final last10 = normPhone.substring(normPhone.length - 10);
    return state.records.any((r) {
      if (excludeAdmissionId != null && r.admissionId == excludeAdmissionId) {
        return false;
      }
      final existingPhone = r.phoneNumber.replaceAll(RegExp(r'\D'), '');
      return existingPhone.endsWith(last10) && r.courseName == courseName;
    });
  }

  AdmissionRecord addAdmission({
    required String studentName,
    required String stateName,
    required String district,
    required String place,
    required String pinCode,
    required String phoneNumber,
    required EducationCategory educationCategory,
    required String courseName,
    required InstitutionItem institution,
    required String handledById,
    required String handledByName,
  }) {
    final now = DateTime.now();
    final admissionId = _generateNextAdmissionId();

    final created = AdmissionRecord(
      id: 'adm-rec-${now.microsecondsSinceEpoch}',
      admissionId: admissionId,
      studentName: studentName.trim(),
      state: stateName,
      district: district,
      place: place.trim(),
      pinCode: pinCode.trim(),
      phoneNumber: phoneNumber.trim(),
      educationCategory: educationCategory,
      courseName: courseName,
      institutionId: institution.id,
      institutionName: institution.name,
      institutionPhone: institution.contactPhone,
      handledById: handledById,
      handledByName: handledByName,
      status: AdmissionStatus.processing,
      createdAt: now,
      statusHistory: [
        StatusHistoryEntry(
          status: AdmissionStatus.processing,
          changedBy: handledByName,
          changedAt: now,
          notes: 'Application entered and assigned to ${institution.name}',
        ),
      ],
    );

    state = state.copyWith(records: [created, ...state.records]);
    _runPersist(() async {
      try {
        await MkcSupabaseService.insertAdmission(created);
      } on PostgrestException catch (e) {
        if (e.code == '23505') {
          await syncFromSupabase();
          final refreshedId = _generateNextAdmissionId();
          final retried = AdmissionRecord(
            id: created.id,
            admissionId: refreshedId,
            studentName: created.studentName,
            state: created.state,
            district: created.district,
            place: created.place,
            pinCode: created.pinCode,
            phoneNumber: created.phoneNumber,
            educationCategory: created.educationCategory,
            courseName: created.courseName,
            institutionId: created.institutionId,
            institutionName: created.institutionName,
            institutionPhone: created.institutionPhone,
            handledById: created.handledById,
            handledByName: created.handledByName,
            status: created.status,
            createdAt: created.createdAt,
            statusHistory: created.statusHistory,
          );
          await MkcSupabaseService.insertAdmission(retried);
          state = state.copyWith(
            records: state.records
                .map((r) => r.id == created.id ? retried : r)
                .toList(),
          );
        } else {
          rethrow;
        }
      }
    });
    return created;
  }

  /// Edits an existing admission application without ever deleting or removing history/records.
  /// Completed admissions may only be edited by [AdminRole.superAdmin].
  AdmissionRecord? updateAdmission({
    required String admissionId,
    required String studentName,
    required String stateName,
    required String district,
    required String place,
    required String pinCode,
    required String phoneNumber,
    required EducationCategory educationCategory,
    required String courseName,
    required InstitutionItem institution,
    required AdminRole? editedByRole,
    required String editedByName,
    String? editNote,
  }) {
    final idx = state.records.indexWhere((r) => r.admissionId == admissionId);
    if (idx == -1) return null;

    final existing = state.records[idx];
    if (!existing.canBeEditedBy(editedByRole)) return null;
    final trimmedNote = editNote?.trim() ?? '';
    final historyNote = trimmedNote.isNotEmpty
        ? 'Application edited: $trimmedNote'
        : 'Application details updated ($courseName, ${institution.name})';

    final updated = existing.copyWith(
      studentName: studentName.trim(),
      state: stateName,
      district: district,
      place: place.trim(),
      pinCode: pinCode.trim(),
      phoneNumber: phoneNumber.trim(),
      educationCategory: educationCategory,
      courseName: courseName,
      institutionId: institution.id,
      institutionName: institution.name,
      institutionPhone: institution.contactPhone,
      statusHistory: [
        ...existing.statusHistory,
        StatusHistoryEntry(
          status: existing.status,
          changedBy: editedByName,
          changedAt: DateTime.now(),
          notes: historyNote,
        ),
      ],
    );

    final updatedList = [...state.records];
    updatedList[idx] = updated;
    state = state.copyWith(records: updatedList);
    _runPersist(
      () => MkcSupabaseService.updateAdmission(
        updated,
        updated.statusHistory.last,
      ),
    );
    return updated;
  }

  /// Registers a new institution with its own email ID and Super-Admin-assigned password.
  /// Restricted strictly to [AdminRole.superAdmin].
  InstitutionItem? addInstitution({
    required AdminRole? byRole,
    required String name,
    required String shortCode,
    required String contactPhone,
    required String email,
    String password = 'MKC@2026',
    Color crestColor = AppColors.royalBlue,
    bool isActive = true,
  }) {
    if (byRole != AdminRole.superAdmin) return null;
    final trimmedName = name.trim();
    final trimmedCode = shortCode.trim().toUpperCase();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();
    if (trimmedName.isEmpty ||
        trimmedCode.isEmpty ||
        trimmedEmail.isEmpty ||
        trimmedPassword.length < 6) {
      return null;
    }

    final created = InstitutionItem(
      id: 'inst-${state.institutions.length + 1}-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
      shortCode: trimmedCode,
      contactPhone: contactPhone.trim(),
      email: trimmedEmail,
      password: trimmedPassword,
      crestColor: crestColor,
      isActive: isActive,
    );
    state = state.copyWith(institutions: [...state.institutions, created]);
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'create_institution',
        'id': created.id,
        'name': created.name,
        'shortCode': created.shortCode,
        'contactPhone': created.contactPhone,
        'email': created.email,
        'password': created.password,
        'crestColor': created.crestColor.toARGB32(),
        'isActive': created.isActive,
      }),
    );
    return created;
  }

  /// Updates an institution's name, short code, phone number, email, or crest color.
  /// Restricted strictly to [AdminRole.superAdmin].
  bool updateInstitutionDetails({
    required AdminRole? byRole,
    required String institutionId,
    required String name,
    required String shortCode,
    required String contactPhone,
    required String email,
    Color? crestColor,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmedName = name.trim();
    final trimmedCode = shortCode.trim().toUpperCase();
    final trimmedPhone = contactPhone.trim();
    final trimmedEmail = email.trim().toLowerCase();
    if (trimmedName.isEmpty ||
        trimmedCode.isEmpty ||
        trimmedPhone.isEmpty ||
        trimmedEmail.isEmpty) {
      return false;
    }
    if (!state.institutions.any((i) => i.id == institutionId)) return false;
    final duplicate = state.institutions.any(
      (i) =>
          i.id != institutionId &&
          (i.email.toLowerCase() == trimmedEmail ||
              i.shortCode.toUpperCase() == trimmedCode),
    );
    if (duplicate) return false;

    state = state.copyWith(
      institutions: state.institutions
          .map(
            (i) => i.id == institutionId
                ? i.copyWith(
                    name: trimmedName,
                    shortCode: trimmedCode,
                    contactPhone: trimmedPhone,
                    email: trimmedEmail,
                    crestColor: crestColor,
                  )
                : i,
          )
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_institution_details',
        'institutionId': institutionId,
        'name': trimmedName,
        'shortCode': trimmedCode,
        'contactPhone': trimmedPhone,
        'email': trimmedEmail,
        if (crestColor != null) 'crestColor': crestColor.toARGB32(),
      }),
    );
    return true;
  }

  /// Enables or disables login access for an institution. Restricted to [AdminRole.superAdmin].
  bool toggleInstitutionAccess({
    required AdminRole? byRole,
    required String institutionId,
    required bool isActive,
    void Function(String message)? onPersistError,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    state = state.copyWith(
      institutions: state.institutions
          .map((i) => i.id == institutionId ? i.copyWith(isActive: isActive) : i)
          .toList(),
    );
    _runAdminSync(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'toggle_institution_access',
        'institutionId': institutionId,
        'isActive': isActive,
      }),
      onPersistError: onPersistError,
    );
    return true;
  }

  void _runAdminSync(
    Future<void> Function() task, {
    void Function(String message)? onPersistError,
  }) {
    if (!MkcSupabaseService.isEnabled) return;
    unawaited(
      task().catchError((Object e) async {
        await syncFromSupabase();
        onPersistError?.call(e.toString());
      }),
    );
  }

  /// Changes an institution admin password. Restricted strictly to [AdminRole.superAdmin].
  bool updateInstitutionPassword({
    required AdminRole? byRole,
    required String institutionId,
    required String newPassword,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmed = newPassword.trim();
    if (trimmed.length < 6) return false;
    state = state.copyWith(
      institutions: state.institutions
          .map((i) => i.id == institutionId ? i.copyWith(password: trimmed) : i)
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_institution_password',
        'institutionId': institutionId,
        'newPassword': trimmed,
      }),
    );
    return true;
  }

  /// Deletes an institution and its offered courses. Restricted strictly to [AdminRole.superAdmin].
  /// Keeps at least one institution in offline demo/test mode so demo views remain valid.
  bool deleteInstitution({
    required AdminRole? byRole,
    required String institutionId,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    if (!MkcSupabaseService.isEnabled && state.institutions.length <= 1) {
      return false;
    }
    if (!state.institutions.any((i) => i.id == institutionId)) return false;

    state = state.copyWith(
      institutions:
          state.institutions.where((i) => i.id != institutionId).toList(),
      courses:
          state.courses.where((c) => c.institutionId != institutionId).toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'delete_institution',
        'institutionId': institutionId,
      }),
    );
    return true;
  }

  /// Adds an Admission Admin account with email ID & password set by Super Admin.
  AdmissionAdminAccount? addAdmissionAdmin({
    required AdminRole? byRole,
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    bool isActive = true,
  }) {
    if (byRole != AdminRole.superAdmin) return null;
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPhone = phoneNumber.trim();
    final trimmedPass = password.trim();
    if (trimmedName.isEmpty ||
        trimmedEmail.isEmpty ||
        trimmedPhone.isEmpty ||
        trimmedPass.length < 6) {
      return null;
    }
    if (state.admissionAdmins.any((a) => a.email.toLowerCase() == trimmedEmail)) {
      return null;
    }

    final created = AdmissionAdminAccount(
      id: 'adm-${state.admissionAdmins.length + 1}-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
      email: trimmedEmail,
      phoneNumber: trimmedPhone,
      password: trimmedPass,
      isActive: isActive,
    );
    state = state.copyWith(
      admissionAdmins: [...state.admissionAdmins, created],
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'create_admin',
        'id': created.id,
        'role': 'admission_admin',
        'name': created.name,
        'email': created.email,
        'phoneNumber': created.phoneNumber,
        'password': created.password,
        'isActive': created.isActive,
      }),
    );
    return created;
  }

  /// Updates an Admission Admin's name, email ID, or phone number.
  /// Restricted strictly to [AdminRole.superAdmin].
  bool updateAdmissionAdminDetails({
    required AdminRole? byRole,
    required String adminId,
    required String name,
    required String email,
    required String phoneNumber,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPhone = phoneNumber.trim();
    if (trimmedName.isEmpty || trimmedEmail.isEmpty || trimmedPhone.isEmpty) {
      return false;
    }
    if (!state.admissionAdmins.any((a) => a.id == adminId)) return false;
    final duplicate = state.admissionAdmins.any(
      (a) => a.id != adminId && a.email.toLowerCase() == trimmedEmail,
    );
    if (duplicate) return false;

    state = state.copyWith(
      admissionAdmins: state.admissionAdmins
          .map(
            (a) => a.id == adminId
                ? a.copyWith(
                    name: trimmedName,
                    email: trimmedEmail,
                    phoneNumber: trimmedPhone,
                  )
                : a,
          )
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_admin_details',
        'adminId': adminId,
        'name': trimmedName,
        'email': trimmedEmail,
        'phoneNumber': trimmedPhone,
      }),
    );
    return true;
  }

  /// Enables or disables login access for an Admission Admin. Restricted to [AdminRole.superAdmin].
  bool toggleAdmissionAdminAccess({
    required AdminRole? byRole,
    required String adminId,
    required bool isActive,
    void Function(String message)? onPersistError,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    state = state.copyWith(
      admissionAdmins: state.admissionAdmins
          .map((a) => a.id == adminId ? a.copyWith(isActive: isActive) : a)
          .toList(),
    );
    _runAdminSync(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'toggle_admin_access',
        'adminId': adminId,
        'isActive': isActive,
      }),
      onPersistError: onPersistError,
    );
    return true;
  }

  /// Changes an Admission Admin password. Restricted strictly to [AdminRole.superAdmin].
  bool updateAdmissionAdminPassword({
    required AdminRole? byRole,
    required String adminId,
    required String newPassword,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmed = newPassword.trim();
    if (trimmed.length < 6) return false;
    state = state.copyWith(
      admissionAdmins: state.admissionAdmins
          .map((a) => a.id == adminId ? a.copyWith(password: trimmed) : a)
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_admin_password',
        'adminId': adminId,
        'newPassword': trimmed,
      }),
    );
    return true;
  }

  /// Deletes an Admission Admin account. Restricted strictly to [AdminRole.superAdmin].
  bool deleteAdmissionAdmin({
    required AdminRole? byRole,
    required String adminId,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final exists = state.admissionAdmins.any((a) => a.id == adminId);
    if (!exists) return false;
    state = state.copyWith(
      admissionAdmins:
          state.admissionAdmins.where((a) => a.id != adminId).toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'delete_admin',
        'adminId': adminId,
      }),
    );
    return true;
  }

  /// Adds a Super Admin account with email ID & password set by Super Admin.
  SuperAdminAccount? addSuperAdmin({
    required AdminRole? byRole,
    required String name,
    required String email,
    required String phoneNumber,
    required String password,
    bool isActive = true,
  }) {
    if (byRole != AdminRole.superAdmin) return null;
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPhone = phoneNumber.trim();
    final trimmedPass = password.trim();
    if (trimmedName.isEmpty ||
        trimmedEmail.isEmpty ||
        trimmedPhone.isEmpty ||
        trimmedPass.length < 6) {
      return null;
    }
    if (state.superAdmins.any((s) => s.email.toLowerCase() == trimmedEmail)) {
      return null;
    }

    final created = SuperAdminAccount(
      id: 'super-${state.superAdmins.length + 1}-${DateTime.now().microsecondsSinceEpoch}',
      name: trimmedName,
      email: trimmedEmail,
      phoneNumber: trimmedPhone,
      password: trimmedPass,
      isActive: isActive,
    );
    state = state.copyWith(
      superAdmins: [...state.superAdmins, created],
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'create_admin',
        'id': created.id,
        'role': 'super_admin',
        'name': created.name,
        'email': created.email,
        'phoneNumber': created.phoneNumber,
        'password': created.password,
        'isActive': created.isActive,
      }),
    );
    return created;
  }

  /// Updates a Super Admin's name, email ID, or phone number.
  /// Restricted strictly to [AdminRole.superAdmin].
  bool updateSuperAdminDetails({
    required AdminRole? byRole,
    required String superAdminId,
    required String name,
    required String email,
    required String phoneNumber,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmedName = name.trim();
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPhone = phoneNumber.trim();
    if (trimmedName.isEmpty || trimmedEmail.isEmpty || trimmedPhone.isEmpty) {
      return false;
    }
    if (!state.superAdmins.any((s) => s.id == superAdminId)) return false;
    final duplicate = state.superAdmins.any(
      (s) => s.id != superAdminId && s.email.toLowerCase() == trimmedEmail,
    );
    if (duplicate) return false;

    state = state.copyWith(
      superAdmins: state.superAdmins
          .map(
            (s) => s.id == superAdminId
                ? s.copyWith(
                    name: trimmedName,
                    email: trimmedEmail,
                    phoneNumber: trimmedPhone,
                  )
                : s,
          )
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_admin_details',
        'adminId': superAdminId,
        'name': trimmedName,
        'email': trimmedEmail,
        'phoneNumber': trimmedPhone,
      }),
    );
    return true;
  }

  /// Enables or disables login access for a Super Admin (at least 1 active Super Admin must remain).
  bool toggleSuperAdminAccess({
    required AdminRole? byRole,
    required String superAdminId,
    required bool isActive,
    String? currentActorEmail,
    void Function(String message)? onPersistError,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final target = state.superAdmins.cast<SuperAdminAccount?>().firstWhere(
          (s) => s?.id == superAdminId,
          orElse: () => null,
        );
    if (target == null) return false;
    if (!isActive) {
      if (currentActorEmail != null &&
          target.email.toLowerCase() == currentActorEmail.toLowerCase()) {
        return false;
      }
      final remainingActive = state.superAdmins
          .where((s) => s.id != superAdminId && s.isActive)
          .length;
      if (remainingActive == 0) return false;
    }
    state = state.copyWith(
      superAdmins: state.superAdmins
          .map((s) => s.id == superAdminId ? s.copyWith(isActive: isActive) : s)
          .toList(),
    );
    _runAdminSync(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'toggle_admin_access',
        'adminId': superAdminId,
        'isActive': isActive,
      }),
      onPersistError: onPersistError,
    );
    return true;
  }

  /// Changes a Super Admin password. Restricted strictly to [AdminRole.superAdmin].
  bool updateSuperAdminPassword({
    required AdminRole? byRole,
    required String superAdminId,
    required String newPassword,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final trimmed = newPassword.trim();
    if (trimmed.length < 6) return false;
    state = state.copyWith(
      superAdmins: state.superAdmins
          .map((s) => s.id == superAdminId ? s.copyWith(password: trimmed) : s)
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'update_admin_password',
        'adminId': superAdminId,
        'newPassword': trimmed,
      }),
    );
    return true;
  }

  /// Deletes a Super Admin account (prevents removing the last remaining or currently signed-in Super Admin).
  bool deleteSuperAdmin({
    required AdminRole? byRole,
    required String superAdminId,
    String? currentActorEmail,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    if (state.superAdmins.length <= 1) return false;
    final target = state.superAdmins.cast<SuperAdminAccount?>().firstWhere(
          (s) => s?.id == superAdminId,
          orElse: () => null,
        );
    if (target == null) return false;
    if (currentActorEmail != null &&
        target.email.toLowerCase() == currentActorEmail.toLowerCase()) {
      return false;
    }
    state = state.copyWith(
      superAdmins:
          state.superAdmins.where((s) => s.id != superAdminId).toList(),
    );
    _runPersist(
      () => MkcSupabaseService.invokeAdminAccounts({
        'action': 'delete_admin',
        'adminId': superAdminId,
      }),
    );
    return true;
  }

  /// Hides or unhides an admission record from Admission Admin, Institution Admin, or Both.
  /// Restricted strictly to [AdminRole.superAdmin].
  AdmissionRecord? setAdmissionVisibility({
    required AdminRole? byRole,
    required String admissionId,
    required bool hideFromAdmissionAdmin,
    required bool hideFromInstitutionAdmin,
    void Function(String message)? onPersistError,
  }) {
    if (byRole != AdminRole.superAdmin) return null;
    final idx = state.records.indexWhere((r) => r.admissionId == admissionId);
    if (idx == -1) return null;

    final updated = state.records[idx].copyWith(
      hiddenFromAdmissionAdmin: hideFromAdmissionAdmin,
      hiddenFromInstitutionAdmin: hideFromInstitutionAdmin,
    );
    final updatedList = [...state.records];
    updatedList[idx] = updated;
    state = state.copyWith(records: updatedList);
    if (MkcSupabaseService.isEnabled) {
      unawaited(
        MkcSupabaseService.setAdmissionVisibility(
          admissionRecordId: updated.id,
          hideFromAdmissionAdmin: hideFromAdmissionAdmin,
          hideFromInstitutionAdmin: hideFromInstitutionAdmin,
        ).catchError((Object e) async {
          await syncFromSupabase(role: _activeSyncRole ?? AdminRole.superAdmin);
          onPersistError?.call(e.toString());
        }),
      );
    }
    return updated;
  }

  /// Permanently deletes an admission enquiry record and its follow-ups.
  /// Restricted strictly to [AdminRole.superAdmin]; Admission Admin and Institution Admin return `false`.
  bool deleteAdmission({
    required AdminRole? byRole,
    required String admissionId,
    void Function(String message)? onPersistError,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final idx = state.records.indexWhere((r) => r.admissionId == admissionId);
    if (idx == -1) return false;

    final target = state.records[idx];
    final updatedRecords = [...state.records]..removeAt(idx);
    final updatedFollowUps =
        state.followUps.where((f) => f.admissionId != admissionId).toList();
    state = state.copyWith(
      records: updatedRecords,
      followUps: updatedFollowUps,
    );
    if (MkcSupabaseService.isEnabled) {
      unawaited(
        MkcSupabaseService.deleteAdmission(target.id).catchError((
          Object e,
        ) async {
          await syncFromSupabase(
            role: _activeSyncRole ?? AdminRole.superAdmin,
          );
          onPersistError?.call(e.toString());
        }),
      );
    }
    return true;
  }

  /// Updates an admission status during Institution Admin review or Super Admin override.
  /// Completed admissions remain locked for non-Super Admins.
  AdmissionRecord? updateAdmissionStatus({
    required String admissionId,
    required AdmissionStatus newStatus,
    required AdminRole? byRole,
    required String? actorInstitutionId,
    required String changedByName,
    required String notes,
  }) {
    final idx = state.records.indexWhere((r) => r.admissionId == admissionId);
    if (idx == -1) return null;

    final existing = state.records[idx];
    final isAllowedInstitution =
        byRole == AdminRole.institutionAdmin && actorInstitutionId == existing.institutionId;
    if (byRole != AdminRole.superAdmin && !isAllowedInstitution) {
      return null;
    }
    if (existing.status == AdmissionStatus.completed && byRole != AdminRole.superAdmin) {
      return null;
    }

    final trimmedNotes = notes.trim();
    if ((newStatus == AdmissionStatus.processing || newStatus == AdmissionStatus.denied) &&
        trimmedNotes.isEmpty) {
      return null;
    }

    final cleanNotes = trimmedNotes.isNotEmpty
        ? trimmedNotes
        : 'Status updated to ${newStatus.name}';
    final now = DateTime.now();

    final updatedProcessingComments = newStatus == AdmissionStatus.processing
        ? [
            ProcessingCommentEntry(
              id: 'pc-${now.microsecondsSinceEpoch}-${existing.processingComments.length + 1}',
              authorRole: byRole ?? AdminRole.institutionAdmin,
              authorName: changedByName,
              comment: cleanNotes,
              createdAt: now,
            ),
            ...existing.processingComments,
          ]
        : existing.processingComments;

    final updated = existing.copyWith(
      status: newStatus,
      processingComments: updatedProcessingComments,
      statusHistory: [
        ...existing.statusHistory,
        StatusHistoryEntry(
          status: newStatus,
          changedBy: changedByName,
          changedAt: now,
          notes: cleanNotes,
        ),
      ],
    );

    final updatedList = [...state.records];
    updatedList[idx] = updated;
    state = state.copyWith(records: updatedList);
    _runPersist(
      () => MkcSupabaseService.updateAdmissionStatus(
        updated: updated,
        historyEntry: updated.statusHistory.last,
        newComment: newStatus == AdmissionStatus.processing
            ? updatedProcessingComments.first
            : null,
      ),
    );
    return updated;
  }

  /// Records a daily processing reason comment from Institution Admin, Admission Admin, or Super Admin.
  AdmissionRecord? addProcessingComment({
    required String admissionId,
    required AdminRole? authorRole,
    required String? actorInstitutionId,
    required String authorName,
    required String comment,
    DateTime? at,
  }) {
    final cleanComment = comment.trim();
    if (cleanComment.isEmpty || authorRole == null) return null;

    final idx = state.records.indexWhere((r) => r.admissionId == admissionId);
    if (idx == -1) return null;

    final existing = state.records[idx];
    if (existing.status != AdmissionStatus.processing) return null;

    final isAllowedInstitution = authorRole == AdminRole.institutionAdmin &&
        actorInstitutionId == existing.institutionId &&
        existing.isVisibleTo(AdminRole.institutionAdmin);
    final isAllowedAdmissionAdmin = authorRole == AdminRole.admissionAdmin &&
        existing.isVisibleTo(AdminRole.admissionAdmin);
    if (authorRole != AdminRole.superAdmin &&
        !isAllowedInstitution &&
        !isAllowedAdmissionAdmin) {
      return null;
    }

    final timestamp = at ?? DateTime.now();
    final entry = ProcessingCommentEntry(
      id: 'pc-${timestamp.microsecondsSinceEpoch}-${existing.processingComments.length + 1}',
      authorRole: authorRole,
      authorName: authorName,
      comment: cleanComment,
      createdAt: timestamp,
    );
    final roleTag = switch (authorRole) {
      AdminRole.institutionAdmin => 'Institution Admin',
      AdminRole.admissionAdmin => 'Admission Admin',
      AdminRole.superAdmin => 'Super Admin',
    };

    final updated = existing.copyWith(
      processingComments: [entry, ...existing.processingComments],
      statusHistory: [
        ...existing.statusHistory,
        StatusHistoryEntry(
          status: existing.status,
          changedBy: authorName,
          changedAt: timestamp,
          notes: '[$roleTag Daily Comment] $cleanComment',
        ),
      ],
    );

    final updatedList = [...state.records];
    updatedList[idx] = updated;
    state = state.copyWith(records: updatedList);
    _runPersist(
      () => MkcSupabaseService.insertProcessingComment(
        admissionRecordId: updated.id,
        comment: entry,
        historyEntry: updated.statusHistory.last,
      ),
    );
    return updated;
  }

  /// Locks or unlocks an institution's courses: updates both course-addition permission
  /// ([InstitutionItem.canAddCourses]) and all existing courses' enquiry availability
  /// ([CourseItem.enquiriesOpen]) for [institutionId].
  /// Restricted strictly to [AdminRole.superAdmin].
  bool toggleInstitutionCourseLock({
    required AdminRole? byRole,
    required String institutionId,
    required bool canAddCourses,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    state = state.copyWith(
      institutions: state.institutions
          .map(
            (i) => i.id == institutionId
                ? i.copyWith(canAddCourses: canAddCourses)
                : i,
          )
          .toList(),
      courses: state.courses
          .map(
            (c) => c.institutionId == institutionId
                ? c.copyWith(enquiriesOpen: canAddCourses)
                : c,
          )
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.toggleInstitutionCourseLock(
        institutionId: institutionId,
        canAddCourses: canAddCourses,
      ),
    );
    return true;
  }

  /// Adds a course to [institutionId].
  /// Allowed for [AdminRole.superAdmin] (any institution) or that institution's [AdminRole.institutionAdmin]
  /// while [InstitutionItem.canAddCourses] is unlocked.
  CourseItem? addCourseForInstitution({
    required AdminRole? byRole,
    required String? actorInstitutionId,
    required String institutionId,
    required String code,
    required String name,
    required EducationCategory category,
  }) {
    final inst = state.institutions.cast<InstitutionItem?>().firstWhere(
          (i) => i?.id == institutionId,
          orElse: () => null,
        );
    if (inst == null) return null;

    final isSuper = byRole == AdminRole.superAdmin;
    final isUnlockedInstAdmin = byRole == AdminRole.institutionAdmin &&
        actorInstitutionId == institutionId &&
        inst.canAddCourses;
    if (!isSuper && !isUnlockedInstAdmin) {
      return null;
    }
    final trimmedName = name.trim();
    final trimmedCode = code.trim().toUpperCase();
    if (trimmedName.isEmpty || trimmedCode.isEmpty) return null;

    final duplicate = state.courses.any(
      (c) =>
          c.institutionId == institutionId &&
          (c.code.toUpperCase() == trimmedCode ||
              c.name.toLowerCase() == trimmedName.toLowerCase()),
    );
    if (duplicate) return null;

    final created = CourseItem(
      id: 'c-${state.courses.length + 1}-${DateTime.now().microsecondsSinceEpoch}',
      institutionId: institutionId,
      code: trimmedCode,
      name: trimmedName,
      category: category,
    );
    state = state.copyWith(courses: [...state.courses, created]);
    _runPersist(() => MkcSupabaseService.insertCourse(created));
    return created;
  }

  /// Deletes a course from the system. Restricted strictly to [AdminRole.superAdmin].
  bool deleteCourseForInstitution({
    required AdminRole? byRole,
    required String courseId,
  }) {
    if (byRole != AdminRole.superAdmin) return false;
    final exists = state.courses.any((c) => c.id == courseId);
    if (!exists) return false;
    state = state.copyWith(
      courses: state.courses.where((c) => c.id != courseId).toList(),
    );
    _runPersist(() => MkcSupabaseService.deleteCourse(courseId));
    return true;
  }

  /// Stops or reopens enquiries on a course (e.g. when seats are full).
  /// Allowed for [AdminRole.superAdmin] or that course's own [AdminRole.institutionAdmin].
  bool toggleCourseEnquiries({
    required AdminRole? byRole,
    required String? actorInstitutionId,
    required String courseId,
    required bool enquiriesOpen,
  }) {
    final course = state.courses.cast<CourseItem?>().firstWhere(
          (c) => c?.id == courseId,
          orElse: () => null,
        );
    if (course == null) return false;

    final isSuper = byRole == AdminRole.superAdmin;
    final isOwnInst = byRole == AdminRole.institutionAdmin &&
        actorInstitutionId == course.institutionId;
    if (!isSuper && !isOwnInst) return false;

    state = state.copyWith(
      courses: state.courses
          .map(
            (c) =>
                c.id == courseId ? c.copyWith(enquiriesOpen: enquiriesOpen) : c,
          )
          .toList(),
    );
    _runPersist(
      () => MkcSupabaseService.toggleCourseEnquiries(
        courseId: courseId,
        enquiriesOpen: enquiriesOpen,
      ),
    );
    return true;
  }

  void addFollowUp({
    required String admissionId,
    required String studentName,
    required DateTime dueDate,
    required String notes,
  }) {
    final item = FollowUpItem(
      id: 'fu-${DateTime.now().microsecondsSinceEpoch}',
      admissionId: admissionId,
      studentName: studentName,
      dueDate: dueDate,
      notes: notes.trim(),
    );
    state = state.copyWith(followUps: [item, ...state.followUps]);
    _runPersist(() => MkcSupabaseService.insertFollowUp(item));
  }

  void markFollowUpCompleted(String followUpId) {
    final now = DateTime.now();
    state = state.copyWith(
      followUps: state.followUps
          .map((f) => f.id == followUpId
              ? f.copyWith(isCompleted: true, completedAt: now)
              : f)
          .toList(),
    );
    _runPersist(() => MkcSupabaseService.markFollowUpCompleted(followUpId, now));
  }
}

final admissionsProvider = NotifierProvider<AdmissionsNotifier, AdmissionsState>(
  AdmissionsNotifier.new,
);

enum DateFilterPreset {
  all('All'),
  today('Today'),
  yesterday('Yesterday'),
  weekly('Weekly'),
  monthly('Monthly'),
  dateToDate('Date to Date');

  final String label;
  const DateFilterPreset(this.label);
}

enum RecordSort { newest, oldest, nameAZ }

class RecordsFilterState {
  final String search;
  final AdmissionStatus? statusFilter;
  final String? institutionFilter;
  final DateFilterPreset datePreset;
  final DateTime? fromDate;
  final DateTime? toDate;
  final RecordSort sort;

  const RecordsFilterState({
    this.search = '',
    this.statusFilter,
    this.institutionFilter,
    this.datePreset = DateFilterPreset.all,
    this.fromDate,
    this.toDate,
    this.sort = RecordSort.newest,
  });

  RecordsFilterState copyWith({
    String? search,
    AdmissionStatus? statusFilter,
    bool clearStatus = false,
    String? institutionFilter,
    bool clearInstitution = false,
    DateFilterPreset? datePreset,
    DateTime? fromDate,
    DateTime? toDate,
    bool clearDateRange = false,
    RecordSort? sort,
  }) {
    return RecordsFilterState(
      search: search ?? this.search,
      statusFilter: clearStatus ? null : (statusFilter ?? this.statusFilter),
      institutionFilter: clearInstitution ? null : (institutionFilter ?? this.institutionFilter),
      datePreset: datePreset ?? this.datePreset,
      fromDate: clearDateRange ? null : (fromDate ?? this.fromDate),
      toDate: clearDateRange ? null : (toDate ?? this.toDate),
      sort: sort ?? this.sort,
    );
  }
}

class RecordsFilterNotifier extends Notifier<RecordsFilterState> {
  @override
  RecordsFilterState build() => const RecordsFilterState();

  void setSearch(String q) => state = state.copyWith(search: q);

  void setStatus(AdmissionStatus? status) => state = state.copyWith(
        statusFilter: status,
        clearStatus: status == null,
      );

  void setDatePreset(DateFilterPreset preset, {DateTime? from, DateTime? to}) {
    state = state.copyWith(
      datePreset: preset,
      fromDate: from,
      toDate: to,
      clearDateRange: preset != DateFilterPreset.dateToDate,
    );
  }

  void applyFilters({
    AdmissionStatus? status,
    String? institutionId,
    DateFilterPreset? datePreset,
    DateTime? fromDate,
    DateTime? toDate,
  }) {
    state = RecordsFilterState(
      search: state.search,
      statusFilter: status,
      institutionFilter: institutionId,
      datePreset: datePreset ?? state.datePreset,
      fromDate: datePreset == DateFilterPreset.dateToDate ? fromDate : null,
      toDate: datePreset == DateFilterPreset.dateToDate ? toDate : null,
      sort: state.sort,
    );
  }

  void setSort(RecordSort sort) => state = state.copyWith(sort: sort);

  void setInstitution(String? institutionId) => state = state.copyWith(
        institutionFilter: institutionId,
        clearInstitution: institutionId == null,
      );

  void applyDashboardPreset({
    AdmissionStatus? status,
    String? institutionId,
    DateFilterPreset datePreset = DateFilterPreset.all,
  }) {
    state = RecordsFilterState(
      statusFilter: status,
      institutionFilter: institutionId,
      datePreset: datePreset,
    );
  }

  void resetAll() => state = const RecordsFilterState();
}

final recordsFilterProvider =
    NotifierProvider<RecordsFilterNotifier, RecordsFilterState>(
  RecordsFilterNotifier.new,
);

final institutionRecordsFilterProvider =
    NotifierProvider<RecordsFilterNotifier, RecordsFilterState>(
  RecordsFilterNotifier.new,
);

final superRecordsFilterProvider =
    NotifierProvider<RecordsFilterNotifier, RecordsFilterState>(
  RecordsFilterNotifier.new,
);

/// Shared date-preset check used by both Admission Admin and Institution Admin record lists.
bool matchesDateFilterPreset(DateTime createdAt, RecordsFilterState filterState) {
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

  switch (filterState.datePreset) {
    case DateFilterPreset.all:
      return true;
    case DateFilterPreset.today:
      return !createdAt.isBefore(todayStart) && !createdAt.isAfter(todayEnd);
    case DateFilterPreset.yesterday:
      final yStart = todayStart.subtract(const Duration(days: 1));
      final yEnd = todayStart.subtract(const Duration(milliseconds: 1));
      return !createdAt.isBefore(yStart) && !createdAt.isAfter(yEnd);
    case DateFilterPreset.weekly:
      final weekStart = todayStart.subtract(const Duration(days: 6));
      return !createdAt.isBefore(weekStart) && !createdAt.isAfter(todayEnd);
    case DateFilterPreset.monthly:
      final monthStart = todayStart.subtract(const Duration(days: 29));
      return !createdAt.isBefore(monthStart) && !createdAt.isAfter(todayEnd);
    case DateFilterPreset.dateToDate:
      if (filterState.fromDate == null || filterState.toDate == null) return true;
      final fromStart = DateTime(
        filterState.fromDate!.year,
        filterState.fromDate!.month,
        filterState.fromDate!.day,
      );
      final toEnd = DateTime(
        filterState.toDate!.year,
        filterState.toDate!.month,
        filterState.toDate!.day,
        23,
        59,
        59,
        999,
      );
      return !createdAt.isBefore(fromStart) && !createdAt.isAfter(toEnd);
  }
}

/// Applies search, status, optional institution, date range, and sort to admission records.
/// When [viewerRole] is supplied and a record is hidden from that role, search only matches
/// non-PII fields (`admissionId` and `courseName`).
List<AdmissionRecord> filterAndSortAdmissions(
  List<AdmissionRecord> source,
  RecordsFilterState filterState, {
  AdminRole? viewerRole,
}) {
  final q = filterState.search.trim().toLowerCase();
  final filtered = source.where((r) {
    if (filterState.statusFilter != null && r.status != filterState.statusFilter) {
      return false;
    }
    if (filterState.institutionFilter != null &&
        r.institutionId != filterState.institutionFilter) {
      return false;
    }
    if (!matchesDateFilterPreset(r.createdAt, filterState)) return false;
    if (q.isEmpty) return true;
    final hiddenFromViewer = viewerRole != null && !r.isVisibleTo(viewerRole);
    if (hiddenFromViewer) {
      return r.admissionId.toLowerCase().contains(q) ||
          r.courseName.toLowerCase().contains(q);
    }
    return r.studentName.toLowerCase().contains(q) ||
        r.admissionId.toLowerCase().contains(q) ||
        r.place.toLowerCase().contains(q) ||
        r.courseName.toLowerCase().contains(q) ||
        r.phoneNumber.toLowerCase().contains(q);
  }).toList();

  filtered.sort((a, b) => switch (filterState.sort) {
        RecordSort.newest => b.createdAt.compareTo(a.createdAt),
        RecordSort.oldest => a.createdAt.compareTo(b.createdAt),
        RecordSort.nameAZ => a.studentName.compareTo(b.studentName),
      });
  return filtered;
}
