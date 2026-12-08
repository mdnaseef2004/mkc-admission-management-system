import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import '../widgets/status_badge.dart';
import 'supabase_auth_storage.dart';

/// Snapshot of MKC portal tables loaded from Supabase Postgres.
class SupabasePortalSnapshot {
  final List<InstitutionItem> institutions;
  final List<AdmissionAdminAccount> admissionAdmins;
  final List<SuperAdminAccount> superAdmins;
  final List<CourseItem> courses;
  final List<AdmissionRecord> records;
  final List<FollowUpItem> followUps;
  final List<Map<String, dynamic>> passwordResetRows;

  const SupabasePortalSnapshot({
    required this.institutions,
    required this.admissionAdmins,
    required this.superAdmins,
    required this.courses,
    required this.records,
    required this.followUps,
    this.passwordResetRows = const [],
  });
}

/// Centralized Supabase integration for Auth, PostgREST persistence,
/// Edge Function account administration, and Realtime synchronization.
class MkcSupabaseService {
  MkcSupabaseService._();

  static bool _initialized = false;
  static RealtimeChannel? _activeSyncChannel;

  static bool get isEnabled {
    if (!_initialized) return false;
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  static SupabaseClient? get client {
    if (!isEnabled) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  static Future<void> initialize() async {
    if (_initialized) return;
    if (SupabaseConfig.url.isEmpty || SupabaseConfig.publishableKey.isEmpty) {
      return;
    }
    try {
      final webStorage = createPlatformAuthStorage();
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
        authOptions: webStorage != null
            ? FlutterAuthClientOptions(localStorage: webStorage)
            : const FlutterAuthClientOptions(),
      );
      _initialized = true;
    } catch (e) {
      debugPrint('Supabase initialization warning: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Role & enum mappers
  // ---------------------------------------------------------------------------

  static String roleToDb(AdminRole role) => switch (role) {
        AdminRole.admissionAdmin => 'admission_admin',
        AdminRole.institutionAdmin => 'institution_admin',
        AdminRole.superAdmin => 'super_admin',
      };

  static AdminRole? roleFromDb(String? value) => switch (value) {
        'admission_admin' => AdminRole.admissionAdmin,
        'institution_admin' => AdminRole.institutionAdmin,
        'super_admin' => AdminRole.superAdmin,
        _ => null,
      };

  static String statusToDb(AdmissionStatus status) => status.name;

  static AdmissionStatus statusFromDb(String? value) => switch (value) {
        'completed' => AdmissionStatus.completed,
        'denied' => AdmissionStatus.denied,
        _ => AdmissionStatus.processing,
      };

  static String categoryToDb(EducationCategory cat) => cat.name;

  static EducationCategory categoryFromDb(String? value) =>
      EducationCategory.values.cast<EducationCategory?>().firstWhere(
            (c) => c?.name == value,
            orElse: () => null,
          ) ??
      EducationCategory.ug;

  // ---------------------------------------------------------------------------
  // Directory & Full Portal Sync
  // ---------------------------------------------------------------------------

  /// Loads public institution directory (for login portal dropdown before sign-in).
  static Future<List<InstitutionItem>> fetchPublicInstitutions() async {
    final c = client;
    if (c == null) return const [];
    final rows = await c
        .from('institutions')
        .select(
          'id, name, short_code, contact_phone, email, crest_color, is_active, can_add_courses',
        )
        .order('id', ascending: true);
    return (rows as List<dynamic>)
        .map((r) => institutionFromRow(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  /// Fetches all portal tables scoped automatically by Supabase Row Level Security.
  static Future<SupabasePortalSnapshot> fetchFullSnapshot({
    required AdminRole? role,
  }) async {
    final c = client!;
    final results = await Future.wait<dynamic>([
      c
          .from('institutions')
          .select(
            'id, name, short_code, contact_phone, email, crest_color, is_active, can_add_courses',
          )
          .order('id', ascending: true),
      c
          .from('admin_accounts')
          .select('id, role, name, email, phone_number, is_active')
          .order('id', ascending: true),
      c
          .from('courses')
          .select('id, institution_id, code, name, category, enquiries_open')
          .order('id', ascending: true),
      c.rpc('get_portal_admissions'),
      c
          .from('admission_status_history')
          .select()
          .order('changed_at', ascending: true),
      c
          .from('processing_comments')
          .select()
          .order('created_at', ascending: false),
      role == AdminRole.institutionAdmin
          ? Future<List<dynamic>>.value(const [])
          : c.from('follow_ups').select().order('due_date', ascending: true),
      role == AdminRole.superAdmin
          ? c
              .from('password_reset_requests')
              .select()
              .order('requested_at', ascending: false)
          : Future<List<dynamic>>.value(const []),
    ]);

    final institutions = (results[0] as List<dynamic>)
        .map((r) => institutionFromRow(Map<String, dynamic>.from(r as Map)))
        .toList();

    final admissionAdmins = <AdmissionAdminAccount>[];
    final superAdmins = <SuperAdminAccount>[];
    for (final raw in results[1] as List<dynamic>) {
      final row = Map<String, dynamic>.from(raw as Map);
      if (row['role'] == 'super_admin') {
        superAdmins.add(superAdminFromRow(row));
      } else if (row['role'] == 'admission_admin') {
        admissionAdmins.add(admissionAdminFromRow(row));
      }
    }

    final courses = (results[2] as List<dynamic>)
        .map((r) => courseFromRow(Map<String, dynamic>.from(r as Map)))
        .toList();

    final historyByRecord = <String, List<StatusHistoryEntry>>{};
    for (final raw in results[4] as List<dynamic>) {
      final row = Map<String, dynamic>.from(raw as Map);
      final recId = row['admission_record_id'] as String;
      (historyByRecord[recId] ??= []).add(
        StatusHistoryEntry(
          status: statusFromDb(row['status'] as String?),
          changedBy: row['changed_by'] as String? ?? '',
          changedAt:
              DateTime.parse(row['changed_at'] as String).toLocal(),
          notes: row['notes'] as String? ?? '',
        ),
      );
    }

    final commentsByRecord = <String, List<ProcessingCommentEntry>>{};
    for (final raw in results[5] as List<dynamic>) {
      final row = Map<String, dynamic>.from(raw as Map);
      final recId = row['admission_record_id'] as String;
      (commentsByRecord[recId] ??= []).add(
        ProcessingCommentEntry(
          id: row['id'] as String,
          authorRole:
              roleFromDb(row['author_role'] as String?) ??
                  AdminRole.admissionAdmin,
          authorName: row['author_name'] as String? ?? '',
          comment: row['comment'] as String? ?? '',
          createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        ),
      );
    }

    final records = (results[3] as List<dynamic>).map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final id = row['id'] as String;
      return admissionFromRow(
        row,
        history: historyByRecord[id] ?? const [],
        comments: commentsByRecord[id] ?? const [],
      );
    }).toList();

    final followUps = (results[6] as List<dynamic>)
        .map((r) => followUpFromRow(Map<String, dynamic>.from(r as Map)))
        .toList();

    final resetRows = (results[7] as List<dynamic>)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();

    return SupabasePortalSnapshot(
      institutions: institutions,
      admissionAdmins: admissionAdmins,
      superAdmins: superAdmins,
      courses: courses,
      records: records,
      followUps: followUps,
      passwordResetRows: resetRows,
    );
  }

  // ---------------------------------------------------------------------------
  // Row deserializers
  // ---------------------------------------------------------------------------

  static InstitutionItem institutionFromRow(Map<String, dynamic> row) {
    return InstitutionItem(
      id: row['id'] as String,
      name: row['name'] as String,
      shortCode: row['short_code'] as String,
      contactPhone: row['contact_phone'] as String? ?? '',
      email: row['email'] as String,
      password: '',
      crestColor: Color((row['crest_color'] as num).toInt()),
      isActive: row['is_active'] as bool? ?? true,
      canAddCourses: row['can_add_courses'] as bool? ?? true,
    );
  }

  static AdmissionAdminAccount admissionAdminFromRow(Map<String, dynamic> row) {
    return AdmissionAdminAccount(
      id: row['id'] as String,
      name: row['name'] as String,
      email: row['email'] as String,
      phoneNumber: row['phone_number'] as String? ?? '',
      password: '',
      isActive: row['is_active'] as bool? ?? true,
    );
  }

  static SuperAdminAccount superAdminFromRow(Map<String, dynamic> row) {
    return SuperAdminAccount(
      id: row['id'] as String,
      name: row['name'] as String,
      email: row['email'] as String,
      phoneNumber: row['phone_number'] as String? ?? '',
      password: '',
      isActive: row['is_active'] as bool? ?? true,
    );
  }

  static CourseItem courseFromRow(Map<String, dynamic> row) {
    return CourseItem(
      id: row['id'] as String,
      institutionId: row['institution_id'] as String,
      code: row['code'] as String,
      name: row['name'] as String,
      category: categoryFromDb(row['category'] as String?),
      enquiriesOpen: row['enquiries_open'] as bool? ?? true,
    );
  }

  static AdmissionRecord admissionFromRow(
    Map<String, dynamic> row, {
    required List<StatusHistoryEntry> history,
    required List<ProcessingCommentEntry> comments,
  }) {
    return AdmissionRecord(
      id: row['id'] as String,
      admissionId: row['admission_id'] as String,
      studentName: row['student_name'] as String,
      state: row['state'] as String,
      district: row['district'] as String,
      place: row['place'] as String,
      pinCode: row['pin_code'] as String,
      phoneNumber: row['phone_number'] as String,
      educationCategory: categoryFromDb(row['education_category'] as String?),
      courseName: row['course_name'] as String,
      institutionId: row['institution_id'] as String,
      institutionName: row['institution_name'] as String,
      institutionPhone: row['institution_phone'] as String,
      handledById: row['handled_by_id'] as String,
      handledByName: row['handled_by_name'] as String,
      status: statusFromDb(row['status'] as String?),
      createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
      statusHistory: history,
      processingComments: comments,
      hiddenFromAdmissionAdmin:
          row['hidden_from_admission_admin'] as bool? ?? false,
      hiddenFromInstitutionAdmin:
          row['hidden_from_institution_admin'] as bool? ?? false,
    );
  }

  static FollowUpItem followUpFromRow(Map<String, dynamic> row) {
    return FollowUpItem(
      id: row['id'] as String,
      admissionId: row['admission_id'] as String,
      studentName: row['student_name'] as String,
      dueDate: DateTime.parse(row['due_date'] as String).toLocal(),
      notes: row['notes'] as String? ?? '',
      isCompleted: row['is_completed'] as bool? ?? false,
      completedAt: row['completed_at'] != null
          ? DateTime.parse(row['completed_at'] as String).toLocal()
          : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Database Mutations
  // ---------------------------------------------------------------------------

  static Future<void> insertAdmission(AdmissionRecord record) async {
    final c = client;
    if (c == null) return;
    await c.from('admissions').insert({
      'id': record.id,
      'admission_id': record.admissionId,
      'student_name': record.studentName,
      'state': record.state,
      'district': record.district,
      'place': record.place,
      'pin_code': record.pinCode,
      'phone_number': record.phoneNumber,
      'education_category': categoryToDb(record.educationCategory),
      'course_name': record.courseName,
      'institution_id': record.institutionId,
      'institution_name': record.institutionName,
      'institution_phone': record.institutionPhone,
      'handled_by_id': record.handledById,
      'handled_by_name': record.handledByName,
      'status': statusToDb(record.status),
      'hidden_from_admission_admin': record.hiddenFromAdmissionAdmin,
      'hidden_from_institution_admin': record.hiddenFromInstitutionAdmin,
      'created_at': record.createdAt.toUtc().toIso8601String(),
    });
    if (record.statusHistory.isNotEmpty) {
      final first = record.statusHistory.first;
      await c.from('admission_status_history').insert({
        'id': 'sh-${DateTime.now().microsecondsSinceEpoch}',
        'admission_record_id': record.id,
        'status': statusToDb(first.status),
        'changed_by': first.changedBy,
        'changed_at': first.changedAt.toUtc().toIso8601String(),
        'notes': first.notes,
      });
    }
  }

  static Future<void> updateAdmission(
    AdmissionRecord updated,
    StatusHistoryEntry historyEntry,
  ) async {
    final c = client;
    if (c == null) return;
    await c.from('admissions').update({
      'student_name': updated.studentName,
      'state': updated.state,
      'district': updated.district,
      'place': updated.place,
      'pin_code': updated.pinCode,
      'phone_number': updated.phoneNumber,
      'education_category': categoryToDb(updated.educationCategory),
      'course_name': updated.courseName,
      'institution_id': updated.institutionId,
      'institution_name': updated.institutionName,
      'institution_phone': updated.institutionPhone,
    }).eq('id', updated.id);

    await c.from('admission_status_history').insert({
      'id': 'sh-${DateTime.now().microsecondsSinceEpoch}',
      'admission_record_id': updated.id,
      'status': statusToDb(historyEntry.status),
      'changed_by': historyEntry.changedBy,
      'changed_at': historyEntry.changedAt.toUtc().toIso8601String(),
      'notes': historyEntry.notes,
    });
  }

  static Future<void> updateAdmissionStatus({
    required AdmissionRecord updated,
    required StatusHistoryEntry historyEntry,
    ProcessingCommentEntry? newComment,
  }) async {
    final c = client;
    if (c == null) return;
    await c
        .from('admissions')
        .update({'status': statusToDb(updated.status)})
        .eq('id', updated.id);

    await c.from('admission_status_history').insert({
      'id': 'sh-${DateTime.now().microsecondsSinceEpoch}',
      'admission_record_id': updated.id,
      'status': statusToDb(historyEntry.status),
      'changed_by': historyEntry.changedBy,
      'changed_at': historyEntry.changedAt.toUtc().toIso8601String(),
      'notes': historyEntry.notes,
    });

    if (newComment != null) {
      await c.from('processing_comments').insert({
        'id': newComment.id,
        'admission_record_id': updated.id,
        'author_role': roleToDb(newComment.authorRole),
        'author_name': newComment.authorName,
        'comment': newComment.comment,
        'created_at': newComment.createdAt.toUtc().toIso8601String(),
      });
    }
  }

  static Future<void> insertProcessingComment({
    required String admissionRecordId,
    required ProcessingCommentEntry comment,
    required StatusHistoryEntry historyEntry,
  }) async {
    final c = client;
    if (c == null) return;
    await c.from('processing_comments').insert({
      'id': comment.id,
      'admission_record_id': admissionRecordId,
      'author_role': roleToDb(comment.authorRole),
      'author_name': comment.authorName,
      'comment': comment.comment,
      'created_at': comment.createdAt.toUtc().toIso8601String(),
    });
    await c.from('admission_status_history').insert({
      'id': 'sh-${DateTime.now().microsecondsSinceEpoch}',
      'admission_record_id': admissionRecordId,
      'status': statusToDb(historyEntry.status),
      'changed_by': historyEntry.changedBy,
      'changed_at': historyEntry.changedAt.toUtc().toIso8601String(),
      'notes': historyEntry.notes,
    });
  }

  static Future<void> setAdmissionVisibility({
    required String admissionRecordId,
    required bool hideFromAdmissionAdmin,
    required bool hideFromInstitutionAdmin,
  }) async {
    final c = client;
    if (c == null) return;
    final activeRole = c.auth.currentUser?.appMetadata['role'] as String?;
    if (activeRole != 'super_admin') {
      throw Exception(
        'Active session is not Super Admin. Please refresh and sign in as Super Admin.',
      );
    }
    final updated = await c
        .from('admissions')
        .update({
          'hidden_from_admission_admin': hideFromAdmissionAdmin,
          'hidden_from_institution_admin': hideFromInstitutionAdmin,
        })
        .eq('id', admissionRecordId)
        .select('id')
        .maybeSingle();
    if (updated == null) {
      throw Exception(
        'Visibility update was rejected. Ensure you are signed in as Super Admin.',
      );
    }
    await _broadcastPortalRefresh('visibility');
  }

  /// Permanently deletes an admission enquiry row and its cascaded history/comments/follow-ups.
  /// Strictly limited to Super Admin sessions by both client check and Postgres RLS/trigger.
  static Future<void> deleteAdmission(String admissionRecordId) async {
    final c = client;
    if (c == null) return;
    final activeRole = c.auth.currentUser?.appMetadata['role'] as String?;
    if (activeRole != 'super_admin') {
      throw Exception(
        'Only Super Admin can delete admission enquiry records.',
      );
    }
    final deleted = await c
        .from('admissions')
        .delete()
        .eq('id', admissionRecordId)
        .select('id')
        .maybeSingle();
    if (deleted == null) {
      throw Exception(
        'Admission deletion was rejected. Ensure you are signed in as Super Admin.',
      );
    }
    await _broadcastPortalRefresh('admission_deleted');
  }

  static Future<void> _broadcastPortalRefresh(String reason) async {
    final ch = _activeSyncChannel;
    if (ch == null) return;
    try {
      await ch.sendBroadcastMessage(
        event: 'portal_refresh',
        payload: {'reason': reason, 'at': DateTime.now().toIso8601String()},
      );
    } catch (_) {
      // Best-effort instant notification across tabs/devices.
    }
  }

  static Future<void> toggleInstitutionCourseLock({
    required String institutionId,
    required bool canAddCourses,
  }) async {
    final c = client;
    if (c == null) return;
    await c
        .from('institutions')
        .update({'can_add_courses': canAddCourses})
        .eq('id', institutionId);
    await c
        .from('courses')
        .update({'enquiries_open': canAddCourses})
        .eq('institution_id', institutionId);
  }

  static Future<void> insertCourse(CourseItem course) async {
    final c = client;
    if (c == null) return;
    await c.from('courses').insert({
      'id': course.id,
      'institution_id': course.institutionId,
      'code': course.code,
      'name': course.name,
      'category': categoryToDb(course.category),
      'enquiries_open': course.enquiriesOpen,
    });
  }

  static Future<void> deleteCourse(String courseId) async {
    final c = client;
    if (c == null) return;
    await c.from('courses').delete().eq('id', courseId);
  }

  static Future<void> toggleCourseEnquiries({
    required String courseId,
    required bool enquiriesOpen,
  }) async {
    final c = client;
    if (c == null) return;
    await c
        .from('courses')
        .update({'enquiries_open': enquiriesOpen})
        .eq('id', courseId);
  }

  static Future<void> insertFollowUp(FollowUpItem item) async {
    final c = client;
    if (c == null) return;
    await c.from('follow_ups').insert({
      'id': item.id,
      'admission_id': item.admissionId,
      'student_name': item.studentName,
      'due_date': item.dueDate.toUtc().toIso8601String(),
      'notes': item.notes,
      'is_completed': item.isCompleted,
      'completed_at': item.completedAt?.toUtc().toIso8601String(),
    });
  }

  static Future<void> markFollowUpCompleted(
    String followUpId,
    DateTime completedAt,
  ) async {
    final c = client;
    if (c == null) return;
    await c.from('follow_ups').update({
      'is_completed': true,
      'completed_at': completedAt.toUtc().toIso8601String(),
    }).eq('id', followUpId);
  }

  static Future<void> submitPasswordResetRequest({
    required String requesterEmail,
    required String roleLabel,
    required DateTime requestedAt,
  }) async {
    final c = client;
    if (c == null) return;
    await c.from('password_reset_requests').insert({
      'id': 'pr-${requestedAt.microsecondsSinceEpoch}',
      'requester_email': requesterEmail,
      'role_label': roleLabel,
      'requested_at': requestedAt.toUtc().toIso8601String(),
      'resolved': false,
    });
  }

  // ---------------------------------------------------------------------------
  // Super Admin Account Management Edge Function Calls
  // ---------------------------------------------------------------------------

  static Future<void> invokeAdminAccounts(Map<String, dynamic> payload) async {
    final c = client;
    if (c == null) return;
    final res = await c.functions.invoke('admin-accounts', body: payload);
    if (res.status < 200 || res.status >= 300) {
      throw Exception('admin-accounts failed (${res.status}): ${res.data}');
    }
    await _broadcastPortalRefresh('admin_accounts');
  }

  // ---------------------------------------------------------------------------
  // Realtime Subscription
  // ---------------------------------------------------------------------------

  static RealtimeChannel? subscribeToPortalChanges(VoidCallback onChanged) {
    final c = client;
    if (c == null) return null;
    const tables = [
      'institutions',
      'admin_accounts',
      'courses',
      'admissions',
      'admission_status_history',
      'processing_comments',
      'follow_ups',
    ];
    final channel = c.channel('mkc-portal-sync');
    for (final table in tables) {
      channel.onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: table,
        callback: (_) => onChanged(),
      );
    }
    channel.onBroadcast(
      event: 'portal_refresh',
      callback: (_) => onChanged(),
    );
    channel.subscribe();
    _activeSyncChannel = channel;
    return channel;
  }

  static Future<void> unsubscribeChannel(RealtimeChannel? channel) async {
    if (_activeSyncChannel == channel) {
      _activeSyncChannel = null;
    }
    final c = client;
    if (c == null || channel == null) return;
    await c.removeChannel(channel);
  }
}
