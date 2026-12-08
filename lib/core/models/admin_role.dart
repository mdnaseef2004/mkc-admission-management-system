import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum AdminRole {
  admissionAdmin,
  institutionAdmin,
  superAdmin,
}

extension AdminRoleX on AdminRole {
  String get title {
    switch (this) {
      case AdminRole.admissionAdmin:
        return 'Admission Admin';
      case AdminRole.institutionAdmin:
        return 'Institution Admin';
      case AdminRole.superAdmin:
        return 'Super Admin';
    }
  }

  String get subtitle {
    switch (this) {
      case AdminRole.admissionAdmin:
        return 'Enter enquiries, manage follow-ups & track leads';
      case AdminRole.institutionAdmin:
        return 'Review assigned institution applications & update status';
      case AdminRole.superAdmin:
        return 'Full system analytics, users, institutions & reports';
    }
  }

  Color get identityColor {
    switch (this) {
      case AdminRole.admissionAdmin:
        return AppColors.admissionYellow;
      case AdminRole.institutionAdmin:
        return AppColors.institutionBlue;
      case AdminRole.superAdmin:
        return AppColors.superPurple;
    }
  }

  Color get softTint {
    switch (this) {
      case AdminRole.admissionAdmin:
        return AppColors.admissionYellowSoft;
      case AdminRole.institutionAdmin:
        return AppColors.institutionBlueSoft;
      case AdminRole.superAdmin:
        return AppColors.superPurpleSoft;
    }
  }

  String get loginRoute {
    switch (this) {
      case AdminRole.admissionAdmin:
        return '/login/admission';
      case AdminRole.institutionAdmin:
        return '/login/institution';
      case AdminRole.superAdmin:
        return '/login/super';
    }
  }
}

class InstitutionBranding {
  final String id;
  final String name;
  final String shortCode;
  final String emailHint;
  final Color crestColor;

  const InstitutionBranding({
    required this.id,
    required this.name,
    required this.shortCode,
    required this.emailHint,
    required this.crestColor,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InstitutionBranding &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

const List<InstitutionBranding> kMkcInstitutions = [
  InstitutionBranding(
    id: 'inst-1',
    name: 'MKC School of Engineering & Tech',
    shortCode: 'MSET',
    emailHint: 'eng.admin@mkc.edu',
    crestColor: AppColors.royalBlue,
  ),
  InstitutionBranding(
    id: 'inst-2',
    name: 'Markaz Unani Medical College',
    shortCode: 'MUMC',
    emailHint: 'unani.admin@mkc.edu',
    crestColor: AppColors.statusCompleted,
  ),
  InstitutionBranding(
    id: 'inst-3',
    name: 'MKC School of Management',
    shortCode: 'MSOM',
    emailHint: 'mgmt.admin@mkc.edu',
    crestColor: AppColors.violet,
  ),
  InstitutionBranding(
    id: 'inst-4',
    name: 'MKC Law & Public Policy Academy',
    shortCode: 'MLPA',
    emailHint: 'law.admin@mkc.edu',
    crestColor: AppColors.deepNavy,
  ),
];
