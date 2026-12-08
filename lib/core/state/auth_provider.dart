import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import '../services/supabase_service.dart';
import 'admissions_provider.dart';
import 'avatar_storage.dart';

class AuthSession {
  final AdminRole role;
  final String displayName;
  final String email;
  final InstitutionBranding? institution;
  final bool rememberMe;
  final Uint8List? profileImageBytes;

  const AuthSession({
    required this.role,
    required this.displayName,
    required this.email,
    this.institution,
    this.rememberMe = false,
    this.profileImageBytes,
  });

  AuthSession copyWith({
    Uint8List? profileImageBytes,
    bool clearProfileImage = false,
  }) {
    return AuthSession(
      role: role,
      displayName: displayName,
      email: email,
      institution: institution,
      rememberMe: rememberMe,
      profileImageBytes: clearProfileImage
          ? null
          : (profileImageBytes ?? this.profileImageBytes),
    );
  }
}

class AuthNotifier extends Notifier<AuthSession?> {
  final Map<String, Uint8List> _cachedAvatars = {};

  @override
  AuthSession? build() => null;

  String? signIn({
    required AdminRole role,
    required String email,
    required String password,
    bool rememberMe = false,
    InstitutionBranding? institution,
  }) {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      return 'Please enter a valid institutional email address.';
    }
    if (trimmedPassword.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    final appState = ref.read(admissionsProvider);
    late final String displayName;
    InstitutionBranding? resolvedInstitution = institution;

    switch (role) {
      case AdminRole.admissionAdmin:
        final account = appState.admissionAdmins
            .cast<AdmissionAdminAccount?>()
            .firstWhere(
              (a) => a?.email.toLowerCase() == trimmedEmail,
              orElse: () => null,
            );
        if (account == null) {
          return 'Admission Admin ID not found. Contact Super Admin.';
        }
        if (!account.isActive) {
          return 'Your Admission Admin access has been disabled by Super Admin.';
        }
        if (account.password != trimmedPassword) {
          return 'Incorrect password. Only Super Admin can change passwords.';
        }
        displayName = account.name;
      case AdminRole.institutionAdmin:
        final matchedInst = institution != null
            ? appState.institutions.cast<InstitutionItem?>().firstWhere(
                  (i) => i?.id == institution.id,
                  orElse: () => null,
                )
            : appState.institutions.cast<InstitutionItem?>().firstWhere(
                  (i) => i?.email.toLowerCase() == trimmedEmail,
                  orElse: () => null,
                );
        if (matchedInst == null) {
          return institution != null
              ? 'This institution has been removed by Super Admin.'
              : 'Institution Admin ID not found. Contact Super Admin.';
        }
        if (!matchedInst.isActive) {
          return 'Access for ${matchedInst.shortCode} is currently disabled by Super Admin.';
        }
        if (matchedInst.email.toLowerCase() != trimmedEmail) {
          return 'Email does not match ${matchedInst.shortCode} institutional ID.';
        }
        if (matchedInst.password != trimmedPassword) {
          return 'Incorrect password. Only Super Admin can change passwords.';
        }
        resolvedInstitution = matchedInst.toBranding();
        displayName = matchedInst.name;
      case AdminRole.superAdmin:
        final superMatch = appState.superAdmins
            .cast<SuperAdminAccount?>()
            .firstWhere(
              (s) => s?.email.toLowerCase() == trimmedEmail,
              orElse: () => null,
            );
        if (superMatch != null) {
          if (!superMatch.isActive) {
            return 'Your Super Admin access has been disabled.';
          }
          if (superMatch.password != trimmedPassword) {
            return 'Incorrect Super Admin password.';
          }
          displayName = superMatch.name;
        } else if (trimmedEmail == kSuperAdminResetEmail) {
          if (trimmedPassword != 'MKC@2026') {
            return 'Incorrect Super Admin password.';
          }
          displayName = 'Dr. Tariq Al-Mansoor';
        } else {
          return 'Super Admin ID not found. Contact primary Super Admin.';
        }
    }

    final avatar = _cachedAvatars[trimmedEmail] ?? loadStoredAvatar(trimmedEmail);
    if (avatar != null) {
      _cachedAvatars[trimmedEmail] = avatar;
    }

    state = AuthSession(
      role: role,
      displayName: displayName,
      email: trimmedEmail,
      institution: resolvedInstitution,
      rememberMe: rememberMe,
      profileImageBytes: avatar,
    );
    return null;
  }

  /// Authenticates against Supabase Auth when initialized, falling back to local [signIn] in tests/offline.
  Future<String?> authenticate({
    required AdminRole role,
    required String email,
    required String password,
    bool rememberMe = false,
    InstitutionBranding? institution,
  }) async {
    if (!MkcSupabaseService.isEnabled) {
      return signIn(
        role: role,
        email: email,
        password: password,
        rememberMe: rememberMe,
        institution: institution,
      );
    }

    final trimmedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedEmail)) {
      return 'Please enter a valid institutional email address.';
    }
    if (trimmedPassword.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    final supabase = MkcSupabaseService.client!;
    try {
      final response = await supabase.auth.signInWithPassword(
        email: trimmedEmail,
        password: trimmedPassword,
      );
      final user = response.user;
      if (user == null) {
        return 'Authentication failed. Please try again.';
      }
      final err = await _applyAuthenticatedUser(
        user: user,
        expectedRole: role,
        expectedInstitution: institution,
        rememberMe: rememberMe,
      );
      if (err != null) {
        await supabase.auth.signOut();
      }
      return err;
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      final code = (e.code ?? '').toLowerCase();
      if (code == 'user_banned' ||
          msg.contains('banned') ||
          msg.contains('user is banned')) {
        return 'Your account access has been disabled by Super Admin.';
      }
      if (msg.contains('invalid login credentials')) {
        return 'Incorrect email or password. Contact Super Admin if needed.';
      }
      return e.message;
    } catch (e) {
      return 'Unable to reach Supabase server: $e';
    }
  }

  /// Restores a previously signed-in Supabase Auth session on browser refresh.
  Future<bool> restoreSupabaseSessionIfNeeded() async {
    if (!MkcSupabaseService.isEnabled) return false;
    final supabase = MkcSupabaseService.client!;
    var session = supabase.auth.currentSession;
    if (session == null) return false;
    if (session.isExpired) {
      try {
        final refreshed = await supabase.auth.refreshSession();
        session = refreshed.session;
      } catch (_) {
        session = null;
      }
    }
    if (session == null) return false;

    final role = MkcSupabaseService.roleFromDb(
      session.user.appMetadata['role'] as String?,
    );
    if (role == null) return false;

    final err = await _applyAuthenticatedUser(
      user: session.user,
      expectedRole: role,
      rememberMe: true,
    );
    if (err != null) {
      await supabase.auth.signOut();
      return false;
    }
    return true;
  }

  Future<String?> _applyAuthenticatedUser({
    required User user,
    required AdminRole expectedRole,
    InstitutionBranding? expectedInstitution,
    required bool rememberMe,
  }) async {
    final appMeta = user.appMetadata;
    final tokenRole = MkcSupabaseService.roleFromDb(appMeta['role'] as String?);
    if (tokenRole != expectedRole) {
      return 'This account belongs to another portal. Please select the matching role.';
    }

    final tokenInstId = appMeta['institution_id'] as String?;
    if (expectedRole == AdminRole.institutionAdmin &&
        expectedInstitution != null &&
        tokenInstId != expectedInstitution.id) {
      return 'Email does not match ${expectedInstitution.shortCode} institutional ID.';
    }

    final notifier = ref.read(admissionsProvider.notifier);
    await notifier.syncFromSupabase(role: expectedRole);
    notifier.startRealtimeSync(expectedRole);

    final appState = ref.read(admissionsProvider);
    final email = (user.email ?? '').trim().toLowerCase();
    late final String displayName;
    InstitutionBranding? resolvedInstitution = expectedInstitution;

    switch (expectedRole) {
      case AdminRole.admissionAdmin:
        final account = appState.admissionAdmins
            .cast<AdmissionAdminAccount?>()
            .firstWhere(
              (a) => a?.email.toLowerCase() == email,
              orElse: () => null,
            );
        if (account == null) {
          return 'Admission Admin ID not found. Contact Super Admin.';
        }
        if (!account.isActive) {
          return 'Your Admission Admin access has been disabled by Super Admin.';
        }
        displayName = account.name;
      case AdminRole.institutionAdmin:
        final instId = tokenInstId ?? expectedInstitution?.id;
        final matchedInst = appState.institutions
            .cast<InstitutionItem?>()
            .firstWhere(
              (i) => i?.id == instId,
              orElse: () => null,
            );
        if (matchedInst == null) {
          return 'This institution has been removed by Super Admin.';
        }
        if (!matchedInst.isActive) {
          return 'Access for ${matchedInst.shortCode} is currently disabled by Super Admin.';
        }
        resolvedInstitution = matchedInst.toBranding();
        displayName = matchedInst.name;
      case AdminRole.superAdmin:
        final superMatch = appState.superAdmins
            .cast<SuperAdminAccount?>()
            .firstWhere(
              (s) => s?.email.toLowerCase() == email,
              orElse: () => null,
            );
        if (superMatch != null) {
          if (!superMatch.isActive) {
            return 'Your Super Admin access has been disabled.';
          }
          displayName = superMatch.name;
        } else if (email == kSuperAdminResetEmail) {
          displayName = 'Dr. Tariq Al-Mansoor';
        } else {
          return 'Super Admin ID not found. Contact primary Super Admin.';
        }
    }

    final avatar = _cachedAvatars[email] ?? loadStoredAvatar(email);
    if (avatar != null) {
      _cachedAvatars[email] = avatar;
    }

    state = AuthSession(
      role: expectedRole,
      displayName: displayName,
      email: email,
      institution: resolvedInstitution,
      rememberMe: rememberMe,
      profileImageBytes: avatar,
    );
    return null;
  }

  /// Updates or clears the signed-in admin's profile picture in memory and storage.
  void updateProfilePicture(Uint8List? bytes) {
    final current = state;
    if (current == null) return;
    if (bytes == null || bytes.isEmpty) {
      _cachedAvatars.remove(current.email);
      saveStoredAvatar(current.email, null);
      state = current.copyWith(clearProfileImage: true);
    } else {
      _cachedAvatars[current.email] = bytes;
      saveStoredAvatar(current.email, bytes);
      state = current.copyWith(profileImageBytes: bytes);
    }
  }

  void signOut({String? revokedReason}) {
    if (revokedReason != null) {
      ref.read(accessRevokedNoticeProvider.notifier).state = revokedReason;
    }
    state = null;
    ref.read(admissionsProvider.notifier).stopRealtimeSync();
    final c = MkcSupabaseService.client;
    if (c != null) {
      unawaited(c.auth.signOut());
    }
  }
}

final authSessionProvider = NotifierProvider<AuthNotifier, AuthSession?>(
  AuthNotifier.new,
);

/// Holds an optional notice when an active session is terminated due to Super Admin disabling access.
final accessRevokedNoticeProvider = StateProvider<String?>((ref) => null);

/// Email desk managed by Super Admin for password reset & credential support.
const String kSuperAdminResetEmail = 'admission@markazknowledgecity.com';

class PasswordResetRequest {
  final String requesterEmail;
  final String roleLabel;
  final DateTime requestedAt;

  const PasswordResetRequest({
    required this.requesterEmail,
    required this.roleLabel,
    required this.requestedAt,
  });
}

class PasswordResetRequestsNotifier extends Notifier<List<PasswordResetRequest>> {
  @override
  List<PasswordResetRequest> build() => const [];

  void submit({required String requesterEmail, required String roleLabel}) {
    final now = DateTime.now();
    final entry = PasswordResetRequest(
      requesterEmail: requesterEmail.trim().toLowerCase(),
      roleLabel: roleLabel,
      requestedAt: now,
    );
    state = [entry, ...state];
    if (MkcSupabaseService.isEnabled) {
      unawaited(
        MkcSupabaseService.submitPasswordResetRequest(
          requesterEmail: entry.requesterEmail,
          roleLabel: entry.roleLabel,
          requestedAt: now,
        ).catchError((_) {}),
      );
    }
  }

  void resolveAt(int index) {
    if (index < 0 || index >= state.length) return;
    final next = [...state]..removeAt(index);
    state = next;
  }
}

final passwordResetRequestsProvider =
    NotifierProvider<PasswordResetRequestsNotifier, List<PasswordResetRequest>>(
  PasswordResetRequestsNotifier.new,
);
