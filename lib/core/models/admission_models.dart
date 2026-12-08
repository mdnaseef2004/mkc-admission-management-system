import 'package:flutter/material.dart';
import '../widgets/status_badge.dart';
import 'admin_role.dart';

enum EducationCategory {
  ug('UG'),
  pg('PG'),
  higherSecondary('Higher Secondary'),
  secondary('Secondary'),
  primary('Primary'),
  lowerPrimary('Lower Primary');

  final String label;
  const EducationCategory(this.label);
}

class CourseItem {
  final String id;
  final String institutionId;
  final String code;
  final String name;
  final EducationCategory category;
  final bool enquiriesOpen;

  const CourseItem({
    required this.id,
    required this.institutionId,
    required this.code,
    required this.name,
    required this.category,
    this.enquiriesOpen = true,
  });

  bool get isSeatFull => !enquiriesOpen;

  CourseItem copyWith({
    String? code,
    String? name,
    EducationCategory? category,
    bool? enquiriesOpen,
  }) {
    return CourseItem(
      id: id,
      institutionId: institutionId,
      code: code ?? this.code,
      name: name ?? this.name,
      category: category ?? this.category,
      enquiriesOpen: enquiriesOpen ?? this.enquiriesOpen,
    );
  }
}

class InstitutionItem {
  final String id;
  final String name;
  final String shortCode;
  final String contactPhone;
  final String email;
  final String password;
  final Color crestColor;
  final bool isActive;
  final bool canAddCourses;

  const InstitutionItem({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.contactPhone,
    required this.email,
    this.password = 'MKC@2026',
    required this.crestColor,
    this.isActive = true,
    this.canAddCourses = true,
  });

  InstitutionItem copyWith({
    String? name,
    String? shortCode,
    String? contactPhone,
    String? email,
    String? password,
    Color? crestColor,
    bool? isActive,
    bool? canAddCourses,
  }) {
    return InstitutionItem(
      id: id,
      name: name ?? this.name,
      shortCode: shortCode ?? this.shortCode,
      contactPhone: contactPhone ?? this.contactPhone,
      email: email ?? this.email,
      password: password ?? this.password,
      crestColor: crestColor ?? this.crestColor,
      isActive: isActive ?? this.isActive,
      canAddCourses: canAddCourses ?? this.canAddCourses,
    );
  }

  InstitutionBranding toBranding() => InstitutionBranding(
        id: id,
        name: name,
        shortCode: shortCode,
        emailHint: email,
        crestColor: crestColor,
      );
}

class AdmissionAdminAccount {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String password;
  final bool isActive;

  const AdmissionAdminAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.password,
    this.isActive = true,
  });

  AdmissionAdminAccount copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    String? password,
    bool? isActive,
  }) {
    return AdmissionAdminAccount(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      password: password ?? this.password,
      isActive: isActive ?? this.isActive,
    );
  }
}

class SuperAdminAccount {
  final String id;
  final String name;
  final String email;
  final String phoneNumber;
  final String password;
  final bool isActive;

  const SuperAdminAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.password,
    this.isActive = true,
  });

  SuperAdminAccount copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    String? password,
    bool? isActive,
  }) {
    return SuperAdminAccount(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      password: password ?? this.password,
      isActive: isActive ?? this.isActive,
    );
  }
}

class StatusHistoryEntry {
  final AdmissionStatus status;
  final String changedBy;
  final DateTime changedAt;
  final String notes;

  const StatusHistoryEntry({
    required this.status,
    required this.changedBy,
    required this.changedAt,
    required this.notes,
  });
}

/// Daily processing reason comment submitted by Institution Admin, Admission Admin, or Super Admin.
class ProcessingCommentEntry {
  final String id;
  final AdminRole authorRole;
  final String authorName;
  final String comment;
  final DateTime createdAt;

  const ProcessingCommentEntry({
    required this.id,
    required this.authorRole,
    required this.authorName,
    required this.comment,
    required this.createdAt,
  });

  String get roleLabel => switch (authorRole) {
        AdminRole.institutionAdmin => 'Institution Admin',
        AdminRole.admissionAdmin => 'Admission Admin',
        AdminRole.superAdmin => 'Super Admin',
      };
}

class FollowUpItem {
  final String id;
  final String admissionId;
  final String studentName;
  final DateTime dueDate;
  final String notes;
  final bool isCompleted;
  final DateTime? completedAt;

  const FollowUpItem({
    required this.id,
    required this.admissionId,
    required this.studentName,
    required this.dueDate,
    required this.notes,
    this.isCompleted = false,
    this.completedAt,
  });

  FollowUpItem copyWith({
    bool? isCompleted,
    DateTime? completedAt,
    String? notes,
    DateTime? dueDate,
  }) {
    return FollowUpItem(
      id: id,
      admissionId: admissionId,
      studentName: studentName,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

class AdmissionRecord {
  final String id;
  final String admissionId;
  final String studentName;
  final String state;
  final String district;
  final String place;
  final String pinCode;
  final String phoneNumber;
  final EducationCategory educationCategory;
  final String courseName;
  final String institutionId;
  final String institutionName;
  final String institutionPhone;
  final String handledById;
  final String handledByName;
  final AdmissionStatus status;
  final DateTime createdAt;
  final List<StatusHistoryEntry> statusHistory;
  final List<ProcessingCommentEntry> processingComments;
  final bool hiddenFromAdmissionAdmin;
  final bool hiddenFromInstitutionAdmin;

  const AdmissionRecord({
    required this.id,
    required this.admissionId,
    required this.studentName,
    required this.state,
    required this.district,
    required this.place,
    required this.pinCode,
    required this.phoneNumber,
    required this.educationCategory,
    required this.courseName,
    required this.institutionId,
    required this.institutionName,
    required this.institutionPhone,
    required this.handledById,
    required this.handledByName,
    required this.status,
    required this.createdAt,
    required this.statusHistory,
    this.processingComments = const [],
    this.hiddenFromAdmissionAdmin = false,
    this.hiddenFromInstitutionAdmin = false,
  });

  static bool isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Whether [role] has already commented a processing reason on [date].
  bool hasDailyCommentForRoleOnDate(AdminRole role, DateTime date) =>
      processingComments.any(
        (c) => c.authorRole == role && isSameCalendarDay(c.createdAt, date),
      );

  /// Whether a daily processing reason comment is currently due for [role] on [now].
  bool isDailyCommentDueForRole(AdminRole role, DateTime now) =>
      status == AdmissionStatus.processing &&
      isVisibleTo(role) &&
      !hasDailyCommentForRoleOnDate(role, now);

  /// Latest processing comment by [role], if any.
  ProcessingCommentEntry? latestCommentForRole(AdminRole role) {
    ProcessingCommentEntry? latest;
    for (final entry in processingComments) {
      if (entry.authorRole != role) continue;
      if (latest == null || entry.createdAt.isAfter(latest.createdAt)) {
        latest = entry;
      }
    }
    return latest;
  }

  /// Only Super Admin may edit a Completed admission; other admins can edit active/non-completed records.
  bool canBeEditedBy(AdminRole? role) =>
      role == AdminRole.superAdmin || status != AdmissionStatus.completed;

  bool get isHiddenAnywhere =>
      hiddenFromAdmissionAdmin || hiddenFromInstitutionAdmin;

  bool isVisibleTo(AdminRole? role) {
    if (role == AdminRole.admissionAdmin) return !hiddenFromAdmissionAdmin;
    if (role == AdminRole.institutionAdmin) return !hiddenFromInstitutionAdmin;
    return true;
  }

  String get hiddenAudienceLabel {
    if (hiddenFromAdmissionAdmin && hiddenFromInstitutionAdmin) {
      return 'Hidden: Both';
    }
    if (hiddenFromAdmissionAdmin) return 'Hidden: Admission Admin';
    if (hiddenFromInstitutionAdmin) return 'Hidden: Institution';
    return '';
  }

  AdmissionRecord copyWith({
    String? studentName,
    String? state,
    String? district,
    String? place,
    String? pinCode,
    String? phoneNumber,
    EducationCategory? educationCategory,
    String? courseName,
    String? institutionId,
    String? institutionName,
    String? institutionPhone,
    AdmissionStatus? status,
    List<StatusHistoryEntry>? statusHistory,
    List<ProcessingCommentEntry>? processingComments,
    bool? hiddenFromAdmissionAdmin,
    bool? hiddenFromInstitutionAdmin,
  }) {
    return AdmissionRecord(
      id: id,
      admissionId: admissionId,
      studentName: studentName ?? this.studentName,
      state: state ?? this.state,
      district: district ?? this.district,
      place: place ?? this.place,
      pinCode: pinCode ?? this.pinCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      educationCategory: educationCategory ?? this.educationCategory,
      courseName: courseName ?? this.courseName,
      institutionId: institutionId ?? this.institutionId,
      institutionName: institutionName ?? this.institutionName,
      institutionPhone: institutionPhone ?? this.institutionPhone,
      handledById: handledById,
      handledByName: handledByName,
      status: status ?? this.status,
      createdAt: createdAt,
      statusHistory: statusHistory ?? this.statusHistory,
      processingComments: processingComments ?? this.processingComments,
      hiddenFromAdmissionAdmin:
          hiddenFromAdmissionAdmin ?? this.hiddenFromAdmissionAdmin,
      hiddenFromInstitutionAdmin:
          hiddenFromInstitutionAdmin ?? this.hiddenFromInstitutionAdmin,
    );
  }
}
