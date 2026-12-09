import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mkc_admission/core/data/india_locations.dart';
import 'package:mkc_admission/core/data/seed_data.dart';
import 'package:mkc_admission/core/models/admin_role.dart';
import 'package:mkc_admission/core/models/admission_models.dart';
import 'package:mkc_admission/core/state/admissions_provider.dart';
import 'package:mkc_admission/core/state/auth_provider.dart';
import 'package:mkc_admission/core/state/daily_report_mailer_provider.dart';
import 'package:mkc_admission/core/theme/app_theme.dart';
import 'package:mkc_admission/core/widgets/status_badge.dart';
import 'package:mkc_admission/features/admission_admin/services/export_service.dart';
import 'package:mkc_admission/features/auth/presentation/admission_admin_login_screen.dart';
import 'package:mkc_admission/features/auth/presentation/institution_admin_login_screen.dart';
import 'package:mkc_admission/features/auth/presentation/splash_screen.dart';
import 'package:mkc_admission/features/auth/presentation/super_admin_login_screen.dart';
import 'package:mkc_admission/features/auth/presentation/widgets/forgot_password_sheet.dart';
import 'package:mkc_admission/features/super_admin/presentation/widgets/report_date_filter_sheet.dart';
import 'package:mkc_admission/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Splash screen renders MKC branding', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SplashScreen(autoNavigate: false),
        ),
      ),
    );

    expect(find.text('MARKAZ KNOWLEDGE CITY'), findsOneWidget);
  });

  testWidgets('Three separate login screens render distinct role titles', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdmissionAdminLoginScreen(),
        ),
      ),
    );
    expect(find.text('Admission Admin Sign In'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const InstitutionAdminLoginScreen(),
        ),
      ),
    );
    expect(find.text('Institution Admin Login'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SuperAdminLoginScreen(),
        ),
      ),
    );
    expect(find.text('Super Admin Sign In'), findsOneWidget);
  });

  testWidgets('Phase 2 Admission Admin flow: Login -> Dashboard -> Add Admission -> Records', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));

    // Splash -> Portal
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Choose Your'), findsOneWidget);

    // Open Admission Admin Login
    await tester.tap(find.text('Admission Admin'));
    await tester.pumpAndSettle();

    // Sign in
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Dashboard renders KPIs & charts
    expect(find.text('Hello, Amina Farooq'), findsOneWidget);
    expect(find.text('Total Entered'), findsOneWidget);
    expect(find.text('Daily Admissions'), findsOneWidget);
    expect(find.text('Last 7 days intake trend'), findsOneWidget);
    expect(find.text('Admission Status Mix'), findsOneWidget);

    // Open Quick Add Admission
    await tester.tap(find.text('Quick Add'));
    await tester.pumpAndSettle();
    expect(find.text('New Admission Entry'), findsOneWidget);

    // Fill student form with PIN auto-lookup
    await tester.enterText(find.widgetWithText(TextFormField, 'Enter full student name'), 'Rashed Ali');
    await tester.enterText(find.widgetWithText(TextFormField, '+91 98765 43210'), '9895123456');
    await tester.enterText(
      find.widgetWithText(TextFormField, '673586 (auto-fills location when known)'),
      '673586',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('PIN matched: Kozhikode, Kerala'), findsOneWidget);

    // Save Admission
    await tester.ensureVisible(find.text('Save Admission'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Admission'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Jump to Records via SnackBar action
    await tester.tap(find.text('View Records'));
    await tester.pumpAndSettle();

    expect(find.text('Rashed Ali'), findsOneWidget);
    expect(find.text('DOWNLOAD'), findsOneWidget);

    // Date filters live inside the Filter sheet (All, Today, Yesterday, Weekly, Monthly, Date to Date)
    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsNWidgets(2));
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Yesterday'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Date to Date'), findsOneWidget);

    // Filtering by Today inside the Filter sheet shows today's entries including Rashed Ali
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();
    expect(find.text('Rashed Ali'), findsOneWidget);

    // Individual student download opens DOWNLOAD STUDENT DATA sheet
    await tester.tap(find.text('Download').first);
    await tester.pumpAndSettle();
    expect(find.text('DOWNLOAD STUDENT DATA'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Dashboard KPI box click filters Records directly (e.g. Completed -> only Completed records)
    await tester.tap(find.byIcon(Icons.home_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Completed').first);
    await tester.pumpAndSettle();
    expect(find.text('Fathima Nihad'), findsOneWidget);
    expect(find.text('Muhammed Anas K.'), findsNothing);
  });

  test('India PIN lookup and CSV/Excel/PDF exports generate valid output', () async {
    final pinMatch = lookupIndianPin('673586');
    expect(pinMatch, isNotNull);
    expect(pinMatch!.state, 'Kerala');
    expect(pinMatch.district, 'Kozhikode');

    final records = buildSeedAdmissions();
    final csv = AdmissionExportService.buildCsvString(records);
    expect(csv, contains('S.No'));
    expect(csv, contains('Handled By'));
    expect(csv, contains('Status'));
    expect(csv, contains('Processing'));
    expect(csv, contains('Total Admissions,${records.length}'));

    final xlsx = AdmissionExportService.buildExcelBytes(records);
    expect(xlsx.isNotEmpty, isTrue);

    final pdf = await AdmissionExportService.buildPdfBytes(
      records: records,
      downloadedBy: 'Amina Farooq',
    );
    expect(pdf.length, greaterThan(500));
  });

  testWidgets('Mobile dashboard renders all 6 KPI labels cleanly without overflow', (tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admission Admin'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.text('Total Entered'), findsOneWidget);
    expect(find.text('Completed'), findsAtLeastNWidgets(1));
    expect(find.text('Processing'), findsAtLeastNWidgets(1));
    expect(find.text('Denied'), findsAtLeastNWidgets(1));
    expect(find.text("Today's Entries"), findsOneWidget);
    expect(find.text('Follow-up Due'), findsOneWidget);
  });

  testWidgets('Profile picture upload sheet, state update, and removal work cleanly',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admission Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Navigate to Profile tab
    await tester.tap(find.byIcon(Icons.person_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Add Profile Photo'), findsOneWidget);

    // Open photo picker sheet
    await tester.tap(find.text('Add Profile Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Picture'), findsOneWidget);
    expect(find.text('Choose Photo'), findsOneWidget);
    expect(find.text('Remove Current Photo'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Update profile picture bytes in AuthNotifier (valid 1x1 PNG)
    final container = ProviderScope.containerOf(
      tester.element(find.text('Add Profile Photo')),
    );
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    container.read(authSessionProvider.notifier).updateProfilePicture(pngBytes);
    await tester.pumpAndSettle();

    expect(find.text('Change Photo'), findsOneWidget);
    await tester.tap(find.text('Change Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Remove Current Photo'), findsOneWidget);

    await tester.tap(find.text('Remove Current Photo'));
    await tester.pumpAndSettle();
    expect(find.text('Add Profile Photo'), findsOneWidget);
  });

  testWidgets('Admission application can be edited in place with zero delete/remove access',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Admission Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Desktop/Laptop (1280x900) KPI cards render as rectangular 3x2 grid (3 in row 1, 3 in row 2)
    final row1Card1 = find
        .ancestor(of: find.text('Total Entered'), matching: find.byType(Material))
        .first;
    final row1Card3 = find
        .ancestor(of: find.text('Processing'), matching: find.byType(Material))
        .first;
    final row2Card1 = find
        .ancestor(of: find.text('Denied'), matching: find.byType(Material))
        .first;
    final row2Card3 = find
        .ancestor(of: find.text('Follow-up Due'), matching: find.byType(Material))
        .first;
    final firstSize = tester.getSize(row1Card1);
    expect(firstSize.width, greaterThan(firstSize.height));
    expect(tester.getTopLeft(row1Card1).dy, tester.getTopLeft(row1Card3).dy);
    expect(tester.getTopLeft(row2Card1).dy, greaterThan(tester.getTopLeft(row1Card1).dy));
    expect(tester.getTopLeft(row2Card1).dy, tester.getTopLeft(row2Card3).dy);

    // Open Records tab
    await tester.tap(find.byIcon(Icons.folder_shared_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Edit'), findsAtLeastNWidgets(1));
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Remove'), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

    // Edit the first record
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Edit Application'), findsOneWidget);
    expect(find.textContaining('cannot be deleted or removed'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Remove'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter full student name'),
      'Muhammed Anas Updated',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final editScrollable = tester.state<ScrollableState>(
      find.ancestor(
        of: find.text('Save Changes'),
        matching: find.byType(Scrollable),
      ).first,
    );
    editScrollable.position.jumpTo(editScrollable.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Save Changes'), findsNothing);
    expect(find.text('Muhammed Anas Updated'), findsOneWidget);

    // Verify timeline logged edit entry and detail screen has no delete/remove actions
    await tester.tap(find.text('Muhammed Anas Updated'));
    await tester.pumpAndSettle();
    final detailScrollable = tester.state<ScrollableState>(
      find.ancestor(
        of: find.textContaining('Application details updated'),
        matching: find.byType(Scrollable),
      ).first,
    );
    detailScrollable.position.jumpTo(detailScrollable.position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(find.textContaining('Application details updated'), findsOneWidget);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Remove'), findsNothing);

    // Navigate back to Records and verify Completed records show Locked and Super Admin Only
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('Locked'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Fathima Nihad'));
    await tester.pumpAndSettle();
    expect(find.text('Super Admin Only'), findsOneWidget);
    expect(find.byIcon(Icons.edit_rounded), findsNothing);
  });

  test('Completed admissions cannot be edited by Admission Admin; only Super Admin can edit', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final state = container.read(admissionsProvider);
    final completedRec = state.records.firstWhere(
      (r) => r.status == AdmissionStatus.completed,
    );
    final inst = state.institutions.first;

    expect(completedRec.canBeEditedBy(AdminRole.admissionAdmin), isFalse);
    expect(completedRec.canBeEditedBy(AdminRole.institutionAdmin), isFalse);
    expect(completedRec.canBeEditedBy(AdminRole.superAdmin), isTrue);

    final deniedByRole = container.read(admissionsProvider.notifier).updateAdmission(
          admissionId: completedRec.admissionId,
          studentName: 'Should Fail',
          stateName: completedRec.state,
          district: completedRec.district,
          place: completedRec.place,
          pinCode: completedRec.pinCode,
          phoneNumber: completedRec.phoneNumber,
          educationCategory: completedRec.educationCategory,
          courseName: completedRec.courseName,
          institution: inst,
          editedByRole: AdminRole.admissionAdmin,
          editedByName: 'Amina Farooq',
        );
    expect(deniedByRole, isNull);

    final allowedForSuperAdmin = container.read(admissionsProvider.notifier).updateAdmission(
          admissionId: completedRec.admissionId,
          studentName: 'Super Admin Corrected',
          stateName: completedRec.state,
          district: completedRec.district,
          place: completedRec.place,
          pinCode: completedRec.pinCode,
          phoneNumber: completedRec.phoneNumber,
          educationCategory: completedRec.educationCategory,
          courseName: completedRec.courseName,
          institution: inst,
          editedByRole: AdminRole.superAdmin,
          editedByName: 'Dr. Tariq Al-Mansoor',
        );
    expect(allowedForSuperAdmin, isNotNull);
    expect(allowedForSuperAdmin!.studentName, 'Super Admin Corrected');
  });

  test('Super Admin adds institutions and Institution Admin adds courses only for their institution', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(admissionsProvider.notifier);

    // Non-Super Admin cannot add institutions
    expect(
      notifier.addInstitution(
        byRole: AdminRole.admissionAdmin,
        name: 'Unauthorized College',
        shortCode: 'UC',
        contactPhone: '+91 495 296 1999',
        email: 'unauth@mkc.edu',
      ),
      isNull,
    );
    expect(
      notifier.addInstitution(
        byRole: AdminRole.institutionAdmin,
        name: 'Unauthorized College',
        shortCode: 'UC',
        contactPhone: '+91 495 296 1999',
        email: 'unauth@mkc.edu',
      ),
      isNull,
    );

    // Super Admin adds a new institution
    final newInst = notifier.addInstitution(
      byRole: AdminRole.superAdmin,
      name: 'MKC College of Pharmacy',
      shortCode: 'MCOP',
      contactPhone: '+91 495 296 1190',
      email: 'pharmacy.admin@mkc.edu',
    );
    expect(newInst, isNotNull);

    // Admission Admin or another institution's admin cannot add courses to newInst
    expect(
      notifier.addCourseForInstitution(
        byRole: AdminRole.admissionAdmin,
        actorInstitutionId: newInst!.id,
        institutionId: newInst.id,
        code: 'BPHARM',
        name: 'Bachelor of Pharmacy',
        category: EducationCategory.ug,
      ),
      isNull,
    );
    expect(
      notifier.addCourseForInstitution(
        byRole: AdminRole.institutionAdmin,
        actorInstitutionId: 'inst-1',
        institutionId: newInst.id,
        code: 'BPHARM',
        name: 'Bachelor of Pharmacy',
        category: EducationCategory.ug,
      ),
      isNull,
    );

    // Particular Institution Admin adds course to its own institution
    final createdCourse = notifier.addCourseForInstitution(
      byRole: AdminRole.institutionAdmin,
      actorInstitutionId: newInst.id,
      institutionId: newInst.id,
      code: 'BPHARM',
      name: 'Bachelor of Pharmacy',
      category: EducationCategory.ug,
    );
    expect(createdCourse, isNotNull);
    expect(createdCourse!.institutionId, newInst.id);

    final instCourses = container.read(admissionsProvider).coursesForInstitution(newInst.id);
    expect(instCourses.map((c) => c.name), contains('Bachelor of Pharmacy'));
    expect(
      container.read(admissionsProvider).coursesForInstitution('inst-1').map((c) => c.name),
      isNot(contains('Bachelor of Pharmacy')),
    );
  });

  testWidgets('Forgot password routes request mail to Super Admin email', (tester) async {
    final uri = buildSuperAdminResetMailtoUri(
      requesterEmail: 'admissions@mkc.edu',
      roleLabel: 'Admission Admin',
    );
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'admission@markazknowledgecity.com');
    expect(uri.query, contains('admissions%40mkc.edu'));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdmissionAdminLoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();

    expect(find.text('admission@markazknowledgecity.com'), findsOneWidget);
    expect(find.text('Send Mail to Super Admin'), findsOneWidget);

    await tester.tap(find.text('Send Mail to Super Admin'));
    await tester.pumpAndSettle();

    expect(find.text('Reset Request Sent'), findsOneWidget);
    expect(
      find.textContaining('admission@markazknowledgecity.com (handled by Super Admin)'),
      findsOneWidget,
    );

    final container = ProviderScope.containerOf(
      tester.element(find.text('Reset Request Sent')),
    );
    final requests = container.read(passwordResetRequestsProvider);
    expect(requests.length, 1);
    expect(requests.first.requesterEmail, 'admissions@mkc.edu');
    expect(requests.first.roleLabel, 'Admission Admin');
  });

  testWidgets('Phase 3 Institution Admin flow: scoped dashboard, status decision, and courses',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Sign in as Institution Admin (defaults to MKC School of Engineering & Tech)
    await tester.tap(find.text('Institution Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Institution Dashboard scoped to MSET (inst-1) with 6 KPI cards (3x2 on desktop)
    expect(find.text('Hello, MKC School of Engineering & Tech'), findsOneWidget);
    expect(find.text('Total Assigned'), findsOneWidget);
    expect(find.text('Pending Review'), findsOneWidget);
    expect(find.text("Today's Entries"), findsOneWidget);
    expect(find.text('Offered Courses'), findsOneWidget);
    expect(find.text('Denied'), findsAtLeastNWidgets(1));
    expect(
      tester.getTopLeft(find.text('Total Assigned')).dy,
      closeTo(tester.getTopLeft(find.text('Pending Review')).dy, 2.0),
    );
    expect(
      tester.getTopLeft(find.text("Today's Entries")).dy,
      closeTo(tester.getTopLeft(find.text('Offered Courses')).dy, 2.0),
    );
    expect(
      tester.getTopLeft(find.text("Today's Entries")).dy,
      greaterThan(tester.getTopLeft(find.text('Total Assigned')).dy),
    );
    expect(find.text('Processing Admissions'), findsOneWidget);
    expect(find.text('Recent Admissions'), findsOneWidget);
    expect(find.text('Learn  •  Innovate  •  Excel'), findsNothing);
    expect(find.textContaining('Muhammed Anas K.'), findsAtLeastNWidgets(1));
    expect(find.text('Fathima Nihad'), findsNothing);

    // Enquiries tab shows MSET enquiries only and supports updating status
    await tester.tap(find.text('Enquiries'));
    await tester.pumpAndSettle();
    expect(find.text('B.Tech Computer Science & AI'), findsOneWidget);
    expect(find.text('BCA Data Science & Cloud'), findsOneWidget);
    expect(find.text('1.'), findsNWidgets(2));
    expect(find.text('MKC-2026-01042'), findsOneWidget);
    expect(find.text('MKC-2026-01037'), findsOneWidget);
    expect(find.text('MKC-2026-01041'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    expect(find.text('Remove'), findsNothing);

    // Mark MKC-2026-01042 Completed and confirm it becomes Locked
    await tester.tap(find.text('Update Status').first);
    await tester.pumpAndSettle();
    expect(find.text('Update Admission Status'), findsOneWidget);
    await tester.tap(find.text('Confirm Status Update'));
    await tester.pumpAndSettle();
    expect(find.text('Locked'), findsOneWidget);

    // Courses tab lets this Institution Admin add a course strictly for MSET
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('MSET Courses'), findsOneWidget);
    await tester.tap(find.text('Add Course'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. BTECH-AI'),
      'BTECH-RB',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. B.Tech Robotics & Automation'),
      'B.Tech Robotics & Automation',
    );
    await tester.tap(find.text('Save Course'));
    await tester.pumpAndSettle();

    expect(find.text('B.Tech Robotics & Automation'), findsOneWidget);

    // Reports tab renders scoped MSET Admission Reports with course filter & details
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('MSET Admission Reports'), findsOneWidget);
    expect(find.text('Export All Records'), findsOneWidget);
    expect(find.text('Course-Wise Application Breakdown'), findsOneWidget);
    expect(find.text('All Courses'), findsOneWidget);
    expect(find.text('View Details'), findsAtLeastNWidgets(1));
    expect(find.text('Total Enquiries'), findsOneWidget);
    await tester.tap(find.text('View Details').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('applications'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Tablet viewport renders Reports summary KPIs cleanly as 2x2 without truncation
    tester.view.physicalSize = const Size(960, 900);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Pending Review')).dy,
      greaterThan(tester.getTopLeft(find.text('Total Enquiries')).dy),
    );

    // Return Home and verify compact mobile viewport renders cleanly across Home & Reports
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    expect(find.text('Total Assigned'), findsOneWidget);
    expect(find.text('Offered Courses'), findsOneWidget);

    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Course-Wise Application Breakdown'), findsOneWidget);
    expect(find.text('Total Enquiries'), findsOneWidget);
  });

  testWidgets(
      'Phase 4 Super Admin flow: central oversight, completed override, and institutions',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Super Admin'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    // Super Admin Dashboard spans all institutions & includes Admin Records shortcut
    expect(find.text('Hello, Dr. Tariq Al-Mansoor'), findsOneWidget);
    expect(find.text('Total Admissions'), findsOneWidget);
    expect(find.text('Admin Records'), findsAtLeastNWidgets(1));
    expect(find.text('Institution Performance'), findsOneWidget);
    expect(find.textContaining('Muhammed Anas K.'), findsAtLeastNWidgets(1));
    expect(find.text('Fathima Nihad'), findsOneWidget);

    // Open Admin Records directly from Dashboard
    await tester.tap(find.text('Admin Records').first);
    await tester.pumpAndSettle();
    expect(find.text('All Admin IDs & Passwords'), findsOneWidget);
    expect(find.text('admissions@mkc.edu'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('eng.admin@mkc.edu'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('eng.admin@mkc.edu'), findsOneWidget);

    // Add a new Admission Admin with Super-Admin-assigned password
    await tester.tap(find.text('Add Admission Admin'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. Rahul Menon'),
      'Rahul Menon',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'rahul.admissions@mkc.edu'),
      'rahul.admissions@mkc.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '+91 98470 22222'),
      '+91 98470 22222',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Minimum 6 characters'),
      'Rahul@2026',
    );
    await tester.tap(find.text('Save Admission Admin'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Rahul Menon'),
      -250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('rahul.admissions@mkc.edu'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Admissions tab shows all institutions, Completed override, and Hide / Unhide sheet
    await tester.tap(find.text('Admissions'));
    await tester.pumpAndSettle();
    expect(find.text('All MKC Admissions'), findsOneWidget);
    expect(find.text('MKC-2026-01041'), findsOneWidget);
    expect(find.text('Delete'), findsAtLeastNWidgets(1));
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Edit (Override)'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Hide').first);
    await tester.pumpAndSettle();
    expect(find.text('Hide to Admission Admin'), findsOneWidget);
    expect(find.text('Hide to Institution'), findsOneWidget);
    expect(find.text('Hide to Both'), findsOneWidget);
    expect(find.text('Unhide (Visible to All)'), findsOneWidget);
    await tester.tap(find.text('Hide to Both'));
    await tester.pumpAndSettle();
    expect(find.text('Hidden: Both'), findsOneWidget);
    await tester.tap(find.text('Hide / Unhide').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unhide (Visible to All)'));
    await tester.pumpAndSettle();
    expect(find.text('Hidden: Both'), findsNothing);

    await tester.ensureVisible(find.text('Edit (Override)').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit (Override)').first);
    await tester.pumpAndSettle();
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Institutions tab lets Super Admin register a new institution with ID, password & phone
    await tester.tap(find.text('Institutions').first);
    await tester.pumpAndSettle();
    expect(find.text('MKC Institutions'), findsOneWidget);
    await tester.tap(find.text('Add Institution'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. MKC School of Architecture'),
      'MKC School of Architecture',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'e.g. MSA'),
      'MSA',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '+91 98470 00000'),
      '+91 98470 55555',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'arch.admin@mkc.edu'),
      'arch.admin@mkc.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Minimum 6 characters'),
      'Arch@2026',
    );
    await tester.ensureVisible(find.text('Save Institution'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Institution'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('MKC School of Architecture'),
      250,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
    expect(find.text('MKC School of Architecture'), findsOneWidget);

    // Central Reports tab
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('MKC Central Reports'), findsOneWidget);
    expect(find.text('Institution-Wise Application Breakdown'), findsOneWidget);

    // Settings / Password Reset Desk tab
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Password Reset Desk'), findsOneWidget);
    expect(find.textContaining('admission@markazknowledgecity.com'), findsAtLeastNWidgets(1));

    // Tablet & Mobile responsive verification without overflow
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(960, 900);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(375, 812);
    await tester.pumpAndSettle();
    expect(find.text('Total Admissions'), findsOneWidget);
    expect(find.text('Admin Records'), findsAtLeastNWidgets(1));
  });

  test('Super Admin credentials, access control, and Hide/Unhide visibility enforcement', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(admissionsProvider.notifier);
    final auth = container.read(authSessionProvider.notifier);

    // Non-Super Admins cannot add Admission Admins, toggle access, or change passwords
    expect(
      notifier.addAdmissionAdmin(
        byRole: AdminRole.admissionAdmin,
        name: 'Fake',
        email: 'fake@mkc.edu',
        phoneNumber: '+91 90000 00000',
        password: 'Password1',
      ),
      isNull,
    );
    expect(
      notifier.updateInstitutionPassword(
        byRole: AdminRole.institutionAdmin,
        institutionId: 'inst-1',
        newPassword: 'Hacked@123',
      ),
      isFalse,
    );

    // Super Admin adds an Admission Admin and signs them in with assigned credentials
    final addedAdm = notifier.addAdmissionAdmin(
      byRole: AdminRole.superAdmin,
      name: 'Rahul Menon',
      email: 'rahul@mkc.edu',
      phoneNumber: '+91 98470 33333',
      password: 'Pass@123',
    );
    expect(addedAdm, isNotNull);
    expect(
      auth.signIn(
        role: AdminRole.admissionAdmin,
        email: 'rahul@mkc.edu',
        password: 'WrongPassword',
      ),
      isNotNull,
    );
    expect(
      auth.signIn(
        role: AdminRole.admissionAdmin,
        email: 'rahul@mkc.edu',
        password: 'Pass@123',
      ),
      isNull,
    );
    expect(container.read(authSessionProvider)?.displayName, 'Rahul Menon');

    // Super Admin changes Institution password and toggles Disable Access -> blocks login
    expect(
      notifier.updateInstitutionPassword(
        byRole: AdminRole.superAdmin,
        institutionId: 'inst-1',
        newPassword: 'NewMset@99',
      ),
      isTrue,
    );
    final mset = container.read(admissionsProvider).institutions.first.toBranding();
    expect(
      auth.signIn(
        role: AdminRole.institutionAdmin,
        email: 'eng.admin@mkc.edu',
        password: 'MKC@2026',
        institution: mset,
      ),
      isNotNull,
    );
    notifier.toggleInstitutionAccess(
      byRole: AdminRole.superAdmin,
      institutionId: 'inst-1',
      isActive: false,
    );
    expect(
      auth.signIn(
        role: AdminRole.institutionAdmin,
        email: 'eng.admin@mkc.edu',
        password: 'NewMset@99',
        institution: mset,
      ),
      contains('disabled'),
    );
    notifier.toggleInstitutionAccess(
      byRole: AdminRole.superAdmin,
      institutionId: 'inst-1',
      isActive: true,
    );
    expect(
      auth.signIn(
        role: AdminRole.institutionAdmin,
        email: 'eng.admin@mkc.edu',
        password: 'NewMset@99',
        institution: mset,
      ),
      isNull,
    );

    // Hide / Unhide per audience (Admission Admin, Institution, Both, Unhide)
    notifier.setAdmissionVisibility(
      byRole: AdminRole.superAdmin,
      admissionId: 'MKC-2026-01042',
      hideFromAdmissionAdmin: true,
      hideFromInstitutionAdmin: false,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.admissionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isFalse,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.institutionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isTrue,
    );

    notifier.setAdmissionVisibility(
      byRole: AdminRole.superAdmin,
      admissionId: 'MKC-2026-01042',
      hideFromAdmissionAdmin: false,
      hideFromInstitutionAdmin: true,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.institutionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isFalse,
    );

    notifier.setAdmissionVisibility(
      byRole: AdminRole.superAdmin,
      admissionId: 'MKC-2026-01042',
      hideFromAdmissionAdmin: true,
      hideFromInstitutionAdmin: true,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.admissionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isFalse,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.institutionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isFalse,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.superAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isTrue,
    );

    notifier.setAdmissionVisibility(
      byRole: AdminRole.superAdmin,
      admissionId: 'MKC-2026-01042',
      hideFromAdmissionAdmin: false,
      hideFromInstitutionAdmin: false,
    );
    expect(
      container
          .read(admissionsProvider)
          .recordsVisibleTo(AdminRole.admissionAdmin)
          .any((r) => r.admissionId == 'MKC-2026-01042'),
      isTrue,
    );
  });

  test(
    'Processing status requires reason & daily comments due independently for Institution and Admission Admin',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);
      final now = DateTime.now();

      // Setting Processing with empty reason is rejected
      final rejected = notifier.updateAdmissionStatus(
        admissionId: 'MKC-2026-01037',
        newStatus: AdmissionStatus.processing,
        byRole: AdminRole.institutionAdmin,
        actorInstitutionId: 'inst-1',
        changedByName: 'MSET Admin',
        notes: '   ',
      );
      expect(rejected, isNull);

      // Setting Processing with reason succeeds & logs Institution Admin comment today
      final accepted = notifier.updateAdmissionStatus(
        admissionId: 'MKC-2026-01037',
        newStatus: AdmissionStatus.processing,
        byRole: AdminRole.institutionAdmin,
        actorInstitutionId: 'inst-1',
        changedByName: 'MSET Admin',
        notes: 'Waiting for original mark sheet',
      );
      expect(accepted, isNotNull);
      expect(accepted!.status, AdmissionStatus.processing);
      expect(
        accepted.hasDailyCommentForRoleOnDate(AdminRole.institutionAdmin, now),
        isTrue,
      );
      expect(
        accepted.hasDailyCommentForRoleOnDate(AdminRole.admissionAdmin, now),
        isFalse,
      );

      // Admission Admin STILL owes today's daily comment even though Institution commented today
      expect(
        container
            .read(admissionsProvider)
            .dailyProcessingCommentsDueFor(role: AdminRole.admissionAdmin, date: now)
            .any((r) => r.admissionId == 'MKC-2026-01037'),
        isTrue,
      );

      // Yesterday's Admission Admin comment does not clear today's due status
      notifier.addProcessingComment(
        admissionId: 'MKC-2026-01037',
        authorRole: AdminRole.admissionAdmin,
        actorInstitutionId: null,
        authorName: 'Amina Farooq',
        comment: 'Called parent yesterday',
        at: now.subtract(const Duration(days: 1)),
      );
      expect(
        container
            .read(admissionsProvider)
            .dailyProcessingCommentsDueFor(role: AdminRole.admissionAdmin, date: now)
            .any((r) => r.admissionId == 'MKC-2026-01037'),
        isTrue,
      );

      // Today's Admission Admin comment satisfies today's due
      notifier.addProcessingComment(
        admissionId: 'MKC-2026-01037',
        authorRole: AdminRole.admissionAdmin,
        actorInstitutionId: null,
        authorName: 'Amina Farooq',
        comment: 'Parent confirmed document submission today',
        at: now,
      );
      expect(
        container
            .read(admissionsProvider)
            .dailyProcessingCommentsDueFor(role: AdminRole.admissionAdmin, date: now)
            .any((r) => r.admissionId == 'MKC-2026-01037'),
        isFalse,
      );
    },
  );

  testWidgets(
    'Institution Processing update requires comment & daily due notifications work for both roles',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MkcAdmissionApp(),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Sign in as Institution Admin (MSET)
      await tester.tap(find.text('Institution Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.textContaining('Daily Processing Notification Due'), findsOneWidget);

      // Go to Enquiries and open Update Status on MKC-2026-01037 (Denied -> Processing)
      await tester.tap(find.text('Enquiries'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Update Status').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Update Status').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Processing').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm Status Update'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please comment the reason why this admission is processing.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextField, 'Processing Reason / Comment *'),
        'Waiting for migration certificate scan',
      );
      await tester.tap(find.text('Confirm Status Update'));
      await tester.pumpAndSettle();
      expect(find.text('Commented Today'), findsOneWidget);
      expect(find.text('Daily Comment Due'), findsOneWidget);

      // Logout -> back to Portal -> sign in as Admission Admin and submit daily comment
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout').last);
      await tester.tap(find.text('Logout').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admission Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.textContaining('Daily Processing Notification Due'), findsOneWidget);

      await tester.tap(find.text('Comment Now'));
      await tester.pumpAndSettle();
      expect(find.text('Daily Processing Notifications'), findsOneWidget);
      await tester.tap(find.text('Comment Reason').first);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Comment Reason for Processing *'),
        'Follow-up completed with student guardian',
      );
      await tester.tap(find.text('Submit Daily Comment'));
      await tester.pumpAndSettle();
      expect(find.text('Commented Today'), findsAtLeastNWidgets(1));
    },
  );

  test(
    'Super Admin deletes institution only & enforces login lock and minimum 1 institution',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);

      final added = notifier.addInstitution(
        byRole: AdminRole.superAdmin,
        name: 'MKC Architecture Academy',
        shortCode: 'MKCAA',
        contactPhone: '+91 495 296 9999',
        email: 'arch@mkc.edu',
        password: r'Arch@2026',
      );
      expect(added, isNotNull);

      notifier.addCourseForInstitution(
        byRole: AdminRole.institutionAdmin,
        actorInstitutionId: added!.id,
        institutionId: added.id,
        code: 'BARCH',
        name: 'B.Arch Architecture',
        category: EducationCategory.ug,
      );

      // Non-Super Admin cannot delete institution
      expect(
        notifier.deleteInstitution(
          byRole: AdminRole.admissionAdmin,
          institutionId: added.id,
        ),
        isFalse,
      );
      expect(
        notifier.deleteInstitution(
          byRole: AdminRole.institutionAdmin,
          institutionId: added.id,
        ),
        isFalse,
      );

      // Super Admin deletes institution & its courses
      expect(
        notifier.deleteInstitution(
          byRole: AdminRole.superAdmin,
          institutionId: added.id,
        ),
        isTrue,
      );
      expect(
        container
            .read(admissionsProvider)
            .institutions
            .any((i) => i.id == added.id),
        isFalse,
      );
      expect(
        container.read(admissionsProvider).coursesForInstitution(added.id),
        isEmpty,
      );

      // Sign-in into deleted institution is blocked cleanly
      final err = container.read(authSessionProvider.notifier).signIn(
            role: AdminRole.institutionAdmin,
            email: added.email,
            password: r'Arch@2026',
            institution: added.toBranding(),
          );
      expect(err, contains('removed'));

      // Cannot delete down below 1 remaining institution
      final remaining = [...container.read(admissionsProvider).institutions];
      for (var i = 0; i < remaining.length - 1; i++) {
        expect(
          notifier.deleteInstitution(
            byRole: AdminRole.superAdmin,
            institutionId: remaining[i].id,
          ),
          isTrue,
        );
      }
      expect(
        notifier.deleteInstitution(
          byRole: AdminRole.superAdmin,
          institutionId: remaining.last.id,
        ),
        isFalse,
      );
    },
  );

  test(
    'Daily 11:59 PM Processing PDF Mailer generates isolated Processing-only reports from admission@markazknowledgecity.com',
    () async {
      expect(
        computeNextElevenFiftyNinePm(DateTime(2026, 12, 2, 16, 30)),
        DateTime(2026, 12, 2, 23, 59),
      );
      expect(
        computeNextElevenFiftyNinePm(DateTime(2026, 12, 2, 23, 59)),
        DateTime(2026, 12, 3, 23, 59),
      );

      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Add a daily comment for MSET processing record MKC-2026-01042
      container.read(admissionsProvider.notifier).addProcessingComment(
            admissionId: 'MKC-2026-01042',
            authorRole: AdminRole.institutionAdmin,
            actorInstitutionId: 'inst-1',
            authorName: 'MSET Admin',
            comment: 'Waiting for verification call',
          );

      final mailer = container.read(dailyReportMailerProvider.notifier);

      // Blocked for non-Super Admin
      expect(
        await mailer.dispatchDailyProcessingReports(
          byRole: AdminRole.institutionAdmin,
        ),
        isEmpty,
      );

      // Super Admin dispatches to all institutions
      final batch = await mailer.dispatchDailyProcessingReports(
        byRole: AdminRole.superAdmin,
      );
      final institutions = container.read(admissionsProvider).institutions;
      expect(batch.length, institutions.length);

      final msetDispatch =
          batch.firstWhere((d) => d.institutionId == 'inst-1');
      expect(msetDispatch.senderEmail, 'admission@markazknowledgecity.com');
      expect(msetDispatch.recipientEmail, 'eng.admin@mkc.edu');
      expect(msetDispatch.processingCount, 1); // Only MKC-2026-01042; Denied MKC-2026-01037 excluded
      expect(msetDispatch.commentCount, 1);
      expect(msetDispatch.emailBody, contains('MKC-2026-01042'));
      expect(msetDispatch.emailBody, contains('Status: Processing'));
      expect(msetDispatch.emailBody, contains('Waiting for verification call'));
      expect(msetDispatch.emailBody, isNot(contains('MKC-2026-01041'))); // No MUMC record
      expect(msetDispatch.emailBody, isNot(contains('MKC-2026-01037'))); // No Denied record
      expect(utf8.decode(msetDispatch.pdfBytes.take(4).toList()), '%PDF');

      // MUMC only has a Completed record in seed data -> 0 processing records
      final mumcDispatch =
          batch.firstWhere((d) => d.institutionId == 'inst-2');
      expect(mumcDispatch.processingCount, 0);
      expect(utf8.decode(mumcDispatch.pdfBytes.take(4).toList()), '%PDF');

      // Super Admin Daily Summary Report includes Institution status/enquiries and Admission Admin daily + total enquiry counts
      final superReport =
          container.read(dailyReportMailerProvider).latestSuperAdminReport;
      expect(superReport, isNotNull);
      expect(superReport!.senderEmail, 'admission@markazknowledgecity.com');
      expect(superReport.recipientEmail, 'superadmin@mkc.edu');
      expect(superReport.summary.totalEnquiries, 7);
      expect(superReport.summary.dailyEnquiries, 1);
      expect(superReport.summary.institutionRows.length, institutions.length);
      expect(superReport.summary.admissionAdminRows.length, 1);
      expect(superReport.summary.admissionAdminRows.first.name, 'Amina Farooq');
      expect(superReport.summary.admissionAdminRows.first.dailyEnquiries, 1);
      expect(superReport.summary.admissionAdminRows.first.totalEnquiries, 7);
      expect(superReport.emailBody, contains('FROM INSTITUTIONS'));
      expect(superReport.emailBody, contains('FROM ADMISSION ADMINS'));
      expect(superReport.emailBody, contains('Daily Enquiries=1 | Total Enquiries=7'));
      expect(utf8.decode(superReport.pdfBytes.take(4).toList()), '%PDF');
    },
  );

  testWidgets(
    'Super Admin deletes an institution and opens Daily 11:59 PM Processing Mailer',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      // Open Reports -> Daily 11:59 PM Mailer
      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Daily 11:59 PM Mailer'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Mail Reports (11:59 PM)'), findsOneWidget);
      expect(find.text('Super Admin Daily Summary Report'), findsOneWidget);
      expect(find.text('From Admission Admins (Daily & Total Enquiries)'), findsOneWidget);
      expect(find.text('From Institutions (Admission Status & Enquiries)'), findsOneWidget);
      expect(find.textContaining('admission@markazknowledgecity.com'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Generate & Queue Daily Reports Now'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Latest Super Admin PDF: MKC_SuperAdmin_Daily_Summary_'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Latest PDF: MKC_MSET_Processing_Report_'),
        250,
      );
      expect(find.textContaining('Latest PDF: MKC_MSET_Processing_Report_'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Open Admin Records and delete an institution via confirmation dialog
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Admin Records').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Institution Admins (5)'));
      await tester.pumpAndSettle();
      expect(find.text('MKC School of Engineering & Tech'), findsAtLeastNWidgets(1));
      await tester.ensureVisible(find.text('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();

      expect(find.text('Delete Institution?'), findsOneWidget);
      await tester.tap(find.text('Delete Institution'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Deleted institution'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('MKC School of Engineering & Tech'), findsNothing);
    },
  );

  test(
    'Super Admin adds/deletes courses, locks/unlocks institution course addition, and stops enquiries when seats full',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);

      // Super Admin adds and deletes a course for inst-1
      final superAdded = notifier.addCourseForInstitution(
        byRole: AdminRole.superAdmin,
        actorInstitutionId: null,
        institutionId: 'inst-1',
        code: 'MECH-AI',
        name: 'B.Tech Mechatronics',
        category: EducationCategory.ug,
      );
      expect(superAdded, isNotNull);

      // Non-Super Admin cannot delete course
      expect(
        notifier.deleteCourseForInstitution(
          byRole: AdminRole.institutionAdmin,
          courseId: superAdded!.id,
        ),
        isFalse,
      );
      expect(
        notifier.deleteCourseForInstitution(
          byRole: AdminRole.admissionAdmin,
          courseId: superAdded.id,
        ),
        isFalse,
      );

      // Super Admin deletes course
      expect(
        notifier.deleteCourseForInstitution(
          byRole: AdminRole.superAdmin,
          courseId: superAdded.id,
        ),
        isTrue,
      );
      expect(
        container
            .read(admissionsProvider)
            .coursesForInstitution('inst-1')
            .any((c) => c.id == superAdded.id),
        isFalse,
      );

      // Super Admin locks inst-1 from adding courses
      expect(
        notifier.toggleInstitutionCourseLock(
          byRole: AdminRole.institutionAdmin,
          institutionId: 'inst-1',
          canAddCourses: false,
        ),
        isFalse,
      );
      expect(
        notifier.toggleInstitutionCourseLock(
          byRole: AdminRole.superAdmin,
          institutionId: 'inst-1',
          canAddCourses: false,
        ),
        isTrue,
      );
      expect(
        notifier.addCourseForInstitution(
          byRole: AdminRole.institutionAdmin,
          actorInstitutionId: 'inst-1',
          institutionId: 'inst-1',
          code: 'CIVIL-1',
          name: 'B.Tech Civil Engineering',
          category: EducationCategory.ug,
        ),
        isNull,
      );

      // Super Admin unlocks inst-1 -> Institution Admin can add courses again
      expect(
        notifier.toggleInstitutionCourseLock(
          byRole: AdminRole.superAdmin,
          institutionId: 'inst-1',
          canAddCourses: true,
        ),
        isTrue,
      );
      expect(
        notifier.addCourseForInstitution(
          byRole: AdminRole.institutionAdmin,
          actorInstitutionId: 'inst-1',
          institutionId: 'inst-1',
          code: 'CIVIL-1',
          name: 'B.Tech Civil Engineering',
          category: EducationCategory.ug,
        ),
        isNotNull,
      );

      // Seats full -> Stop enquiries (only Super Admin & own Institution Admin)
      final course = container.read(admissionsProvider).coursesForInstitution('inst-1').first;
      expect(
        notifier.toggleCourseEnquiries(
          byRole: AdminRole.admissionAdmin,
          actorInstitutionId: null,
          courseId: course.id,
          enquiriesOpen: false,
        ),
        isFalse,
      );
      expect(
        notifier.toggleCourseEnquiries(
          byRole: AdminRole.institutionAdmin,
          actorInstitutionId: 'inst-2',
          courseId: course.id,
          enquiriesOpen: false,
        ),
        isFalse,
      );
      expect(
        notifier.toggleCourseEnquiries(
          byRole: AdminRole.institutionAdmin,
          actorInstitutionId: 'inst-1',
          courseId: course.id,
          enquiriesOpen: false,
        ),
        isTrue,
      );
      expect(
        container.read(admissionsProvider).isCourseOpenForEnquiries(
              institutionId: 'inst-1',
              courseName: course.name,
            ),
        isFalse,
      );
      expect(
        notifier.toggleCourseEnquiries(
          byRole: AdminRole.superAdmin,
          actorInstitutionId: null,
          courseId: course.id,
          enquiriesOpen: true,
        ),
        isTrue,
      );
      expect(
        container.read(admissionsProvider).isCourseOpenForEnquiries(
              institutionId: 'inst-1',
              courseName: course.name,
            ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Super Admin locks course add & Institution stops enquiries on seat-full course in Admission Entry',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Super Admin locks MSET course additions
      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institutions').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lock Courses').first);
      await tester.pumpAndSettle();
      expect(find.text('Courses Locked'), findsOneWidget);

      // Logout -> Sign in as MSET Institution Admin -> verify Add Locked & Stop Enquiries
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout').last);
      await tester.tap(find.text('Logout').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institution Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Courses'));
      await tester.pumpAndSettle();
      expect(find.text('Add Locked'), findsOneWidget);
      expect(
        find.text('Adding new courses is locked by Super Admin for MSET.'),
        findsOneWidget,
      );
      // Super Admin's "Lock Courses" locked all 3 MSET courses cleanly
      expect(find.text('Seats Full • Stopped'), findsNWidgets(3));

      // Institution Admin can still reopen & stop a specific course
      await tester.tap(find.text('Reopen Enquiries').first);
      await tester.pumpAndSettle();
      expect(find.text('Seats Full • Stopped'), findsNWidgets(2));
      await tester.tap(find.text('Seats Full • Stop Enquiries').first);
      await tester.pumpAndSettle();
      expect(find.text('Seats Full • Stopped'), findsNWidgets(3));

      // Logout -> Sign in as Admission Admin -> Add Entry shows stopped warning
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Logout').last);
      await tester.tap(find.text('Logout').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admission Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.text('Enquiries Stopped (Seats Full)'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enquiries Stopped (Seats Full)'), findsOneWidget);
      expect(
        find.textContaining('Seats Full: Enquiries for B.Tech Computer Science & AI at MSET are currently stopped.'),
        findsOneWidget,
      );
    },
  );

  test(
    'Super Admin adds & deletes Super Admins and deletes Admission Admins with self/last guards',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);
      final auth = container.read(authSessionProvider.notifier);

      // Non-Super Admin cannot add or delete Super Admin or Admission Admin
      expect(
        notifier.addSuperAdmin(
          byRole: AdminRole.admissionAdmin,
          name: 'Blocked',
          email: 'blocked@mkc.edu',
          phoneNumber: '+91 98470 00001',
          password: r'Pass@123',
        ),
        isNull,
      );
      expect(
        notifier.deleteAdmissionAdmin(
          byRole: AdminRole.institutionAdmin,
          adminId: 'adm-1',
        ),
        isFalse,
      );

      // Super Admin adds a second Super Admin
      final secondSuper = notifier.addSuperAdmin(
        byRole: AdminRole.superAdmin,
        name: 'Dr. Nadeem Hashmi',
        email: 'nadeem@mkc.edu',
        phoneNumber: '+91 98470 88888',
        password: r'Nadeem@26',
      );
      expect(secondSuper, isNotNull);

      // New Super Admin can sign in
      expect(
        auth.signIn(
          role: AdminRole.superAdmin,
          email: 'nadeem@mkc.edu',
          password: r'Nadeem@26',
        ),
        isNull,
      );

      // Cannot delete currently signed-in primary Super Admin or last Super Admin
      expect(
        notifier.deleteSuperAdmin(
          byRole: AdminRole.superAdmin,
          superAdminId: secondSuper!.id,
          currentActorEmail: 'nadeem@mkc.edu',
        ),
        isFalse,
      );

      // Deleting another Super Admin succeeds when actor is superadmin@mkc.edu
      expect(
        notifier.deleteSuperAdmin(
          byRole: AdminRole.superAdmin,
          superAdminId: secondSuper.id,
          currentActorEmail: 'superadmin@mkc.edu',
        ),
        isTrue,
      );
      expect(
        auth.signIn(
          role: AdminRole.superAdmin,
          email: 'nadeem@mkc.edu',
          password: r'Nadeem@26',
        ),
        contains('not found'),
      );

      // Cannot delete last remaining Super Admin
      expect(
        notifier.deleteSuperAdmin(
          byRole: AdminRole.superAdmin,
          superAdminId: 'super-1',
          currentActorEmail: 'other@mkc.edu',
        ),
        isFalse,
      );

      // Super Admin deletes an Admission Admin & blocks subsequent login
      final adm2 = notifier.addAdmissionAdmin(
        byRole: AdminRole.superAdmin,
        name: 'Rahul Menon',
        email: 'rahul@mkc.edu',
        phoneNumber: '+91 98470 55555',
        password: r'Rahul@123',
      );
      expect(adm2, isNotNull);
      expect(
        notifier.deleteAdmissionAdmin(
          byRole: AdminRole.superAdmin,
          adminId: adm2!.id,
        ),
        isTrue,
      );
      expect(
        auth.signIn(
          role: AdminRole.admissionAdmin,
          email: 'rahul@mkc.edu',
          password: r'Rahul@123',
        ),
        contains('not found'),
      );
    },
  );

  testWidgets(
    'Admin Records supports adding Super Admin and deleting Admission & Super Admins',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admin Records').first);
      await tester.pumpAndSettle();
      expect(find.text('Add Super Admin'), findsOneWidget);

      await tester.tap(find.text('Add Super Admin'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Dr. Nadeem Hashmi'),
        'Dr. Nadeem Hashmi',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'nadeem.super@mkc.edu'),
        'nadeem@mkc.edu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '+91 98470 22222'),
        '+91 98470 88888',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Minimum 6 characters'),
        r'Nadeem@26',
      );
      await tester.tap(find.text('Save Super Admin'));
      await tester.pumpAndSettle();

      expect(find.text('Super Admins (2)'), findsOneWidget);
      await tester.tap(find.text('Super Admins (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Dr. Nadeem Hashmi'), findsOneWidget);

      // Delete the newly added Super Admin
      await tester.ensureVisible(find.text('Delete').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(find.text('Delete Super Admin?'), findsOneWidget);
      await tester.tap(find.text('Delete Super Admin'));
      await tester.pumpAndSettle();
      expect(find.text('Super Admins (1)'), findsOneWidget);
      expect(find.text('Dr. Nadeem Hashmi'), findsNothing);

      // Delete seeded Admission Admin from Admission Admins filter tab
      await tester.tap(find.text('Admission Admins (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Admission Admin?'), findsOneWidget);
      await tester.tap(find.text('Delete Admission Admin'));
      await tester.pumpAndSettle();
      expect(find.text('Admission Admins (0)'), findsOneWidget);
      expect(find.text('Amina Farooq'), findsNothing);
    },
  );

  testWidgets(
    'Super Admin can call Institution and Admission Admin across Completed, Denied, and Processing statuses',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Admissions'));
      await tester.pumpAndSettle();

      // Verify Call Institution & Call Admission Admin across Processing, Completed, and Denied chips
      for (final statusChip in ['Processing', 'Completed', 'Denied']) {
        await tester.tap(find.text(statusChip).first);
        await tester.pumpAndSettle();
        expect(find.text('Call Institution'), findsAtLeastNWidgets(1));
        expect(find.text('Call Admission Admin'), findsAtLeastNWidgets(1));
      }

      // Open Completed record detail (MKC-2026-01041) from Completed tab? Switch to Completed first
      await tester.tap(find.text('Completed').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('MKC-2026-01041'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Call Admission Admin'));
      await tester.pumpAndSettle();
      final callInstBtn = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Call Institution'),
      );
      final callAdminBtn = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Call Admission Admin'),
      );
      expect(callInstBtn.onPressed, isNotNull);
      expect(callAdminBtn.onPressed, isNotNull);
    },
  );

  test(
    'PDF report builds per-institution enquiry count and status breakdown (scoped and multi-institution)',
    () async {
      final records = buildSeedAdmissions();
      final breakdown = AdmissionExportService.buildInstitutionEnquirySummary(records);
      expect(breakdown.length, greaterThan(1));

      final sumTotal = breakdown.fold<int>(0, (acc, r) => acc + r.totalEnquiries);
      expect(sumTotal, records.length);
      for (final row in breakdown) {
        expect(row.completed + row.processing + row.denied, row.totalEnquiries);
      }

      final emptyScoped = AdmissionExportService.buildInstitutionEnquirySummary(
        const [],
        scopeInstitutionName: 'MKC School of Engineering & Tech',
      );
      expect(emptyScoped, hasLength(1));
      expect(emptyScoped.first.institutionName, 'MKC School of Engineering & Tech');
      expect(emptyScoped.first.totalEnquiries, 0);

      final allPdf = await AdmissionExportService.buildPdfBytes(
        records: records,
        downloadedBy: 'Dr. Sulaiman',
      );
      expect(ascii.decode(allPdf.take(5).toList()), '%PDF-');
      expect(allPdf.length, greaterThan(1000));

      final instRecords = records.where((r) => r.institutionId == 'inst-eng').toList();
      final scopedPdf = await AdmissionExportService.buildPdfBytes(
        records: instRecords,
        downloadedBy: 'Dr. Sulaiman',
        scopeInstitutionName: 'MKC School of Engineering & Tech',
      );
      expect(ascii.decode(scopedPdf.take(5).toList()), '%PDF-');
      expect(scopedPdf.length, greaterThan(1000));

      final zeroPdf = await AdmissionExportService.buildPdfBytes(
        records: const [],
        downloadedBy: 'Dr. Sulaiman',
        scopeInstitutionName: 'Markaz Unani Medical College',
      );
      expect(ascii.decode(zeroPdf.take(5).toList()), '%PDF-');
      expect(zeroPdf.length, greaterThan(500));
    },
  );

  testWidgets(
    'Super Admin Central Reports Export opens institution-scoped PDF download sheet',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(find.text('MKC Central Reports'), findsOneWidget);

      // Verify View Details -> sheet opens Course-Wise Breakdown & Applications
      await tester.ensureVisible(find.byKey(const Key('view_details_inst_inst-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('view_details_inst_inst-1')));
      await tester.pumpAndSettle();
      expect(find.text('Course-Wise Breakdown'), findsOneWidget);
      expect(find.textContaining('Applications ('), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Export').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Export').first);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('enquiries & status breakdown'),
        findsOneWidget,
      );
      expect(find.text('Excel'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
      expect(find.text('Sheets'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
    },
  );

  test(
    'Admission Admin PDF report builds admin-wise enquiry counts and status breakdown',
    () async {
      final records = buildSeedAdmissions();
      final adminSummary =
          AdmissionExportService.buildAdmissionAdminEnquirySummary(records);
      expect(adminSummary, isNotEmpty);
      final totalSum =
          adminSummary.fold<int>(0, (acc, r) => acc + r.totalEnquiries);
      expect(totalSum, records.length);
      for (final row in adminSummary) {
        expect(row.completed + row.processing + row.denied, row.totalEnquiries);
      }

      final emptyAdmin =
          AdmissionExportService.buildAdmissionAdminEnquirySummary(
        const [],
        scopeAdmissionAdminName: 'Zainab Khalid',
      );
      expect(emptyAdmin, hasLength(1));
      expect(emptyAdmin.first.adminName, 'Zainab Khalid');
      expect(emptyAdmin.first.totalEnquiries, 0);

      final adminPdf = await AdmissionExportService.buildPdfBytes(
        records: records,
        downloadedBy: 'Dr. Tariq Al-Mansoor',
        scopeAdmissionAdminName: 'Amina Farooq',
        includeAdmissionAdminBreakdown: true,
      );
      expect(ascii.decode(adminPdf.take(5).toList()), '%PDF-');
      expect(adminPdf.length, greaterThan(1000));

      final emptyAdminPdf = await AdmissionExportService.buildPdfBytes(
        records: const [],
        downloadedBy: 'Dr. Tariq Al-Mansoor',
        scopeAdmissionAdminName: 'Zainab Khalid',
        includeAdmissionAdminBreakdown: true,
      );
      expect(ascii.decode(emptyAdminPdf.take(5).toList()), '%PDF-');
      expect(emptyAdminPdf.length, greaterThan(500));
    },
  );

  testWidgets(
    'MKC Central Reports includes Admission Admin breakdown and downloads Admission Admin report',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(
        find.text('Admission Admin-Wise Enquiry Breakdown'),
        findsOneWidget,
      );

      final adminExportBtn = find.byKey(const Key('export_admin_adm-1'));
      await tester.ensureVisible(adminExportBtn);
      await tester.pumpAndSettle();
      await tester.tap(adminExportBtn);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Export Amina Farooq enquiries'),
        findsOneWidget,
      );
      expect(find.text('PDF'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      final exportAllAdminBtn =
          find.byKey(const Key('export_all_admission_admin_reports'));
      await tester.ensureVisible(exportAllAdminBtn);
      await tester.pumpAndSettle();
      await tester.tap(exportAllAdminBtn);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Export Admission Admin enquiry & status breakdown'),
        findsOneWidget,
      );
      expect(find.text('PDF'), findsOneWidget);
    },
  );

  testWidgets(
    'Super Admin Institutions displays color-coded tables, all courses, per-course lock toggle, and omits credential action buttons',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institutions').first);
      await tester.pumpAndSettle();
      expect(find.text('MKC Institutions'), findsOneWidget);

      // Colored institution table containers rendered with distinct crest colors
      final msetTable = tester.widget<Container>(
        find.byKey(const Key('inst_table_inst-1')),
      );
      final mumcTable = tester.widget<Container>(
        find.byKey(const Key('inst_table_inst-2')),
      );
      final msetBorder =
          (msetTable.decoration! as BoxDecoration).border! as Border;
      final mumcBorder =
          (mumcTable.decoration! as BoxDecoration).border! as Border;
      expect(
        msetBorder.top.color,
        isNot(equals(mumcBorder.top.color)),
      );

      // All courses are displayed inline in table rows without hidden sheet buttons
      expect(find.text('Course Name'), findsAtLeastNWidgets(1));
      expect(find.text('B.Tech Computer Science & AI'), findsOneWidget);
      expect(find.text('BCA Data Science & Cloud'), findsOneWidget);
      expect(find.text('Bachelor of Unani Medicine (BUMS)'), findsOneWidget);
      expect(find.text('Lock Course'), findsAtLeastNWidgets(1));

      // Cluttered credential / delete buttons are NOT displayed here
      expect(find.text('Change Password'), findsNothing);
      expect(find.text('Call'), findsNothing);
      expect(find.text('Message'), findsNothing);
      expect(find.text('Disable Access'), findsNothing);
      expect(find.text('Enable Access'), findsNothing);
      expect(find.text('Delete'), findsNothing);

      // Per-course Lock Course toggle locks and unlocks individual course cleanly
      await tester.tap(find.byKey(const Key('lock_course_c-1')));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Course'), findsOneWidget);
      expect(find.text('Locked'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lock_course_c-1')));
      await tester.pumpAndSettle();
      expect(find.text('Unlock Course'), findsNothing);

      // Clicking institution-level "Lock Courses" locks all courses of that institution
      await tester.tap(find.text('Lock Courses').first);
      await tester.pumpAndSettle();
      expect(find.text('Unlock Courses'), findsOneWidget);
      expect(find.text('Locked'), findsNWidgets(3));
      expect(find.text('Unlock Course'), findsNWidgets(3));

      // Clicking "Unlock Courses" unlocks all courses of that institution again
      await tester.tap(find.text('Unlock Courses'));
      await tester.pumpAndSettle();
      expect(find.text('Locked'), findsNothing);
    },
  );

  testWidgets(
    'Dark mode toggle and appearance options are removed across portal and workspaces',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Portal has no dark mode toggle
      expect(find.byIcon(Icons.dark_mode_rounded), findsNothing);
      expect(find.byTooltip('Toggle Light / Dark Mode'), findsNothing);

      // Sign in as Super Admin -> check dashboard, workspace shell, and Settings
      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.dark_mode_rounded), findsNothing);
      expect(find.byTooltip('Toggle Light / Dark Mode'), findsNothing);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Dark Mode'), findsNothing);
      expect(find.text('Dark Appearance'), findsNothing);
    },
  );

  test(
    'Institution courses export generates CSV, Excel, and PDF with Locked/Unlocked course status',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);

      // Lock MSET courses while keeping other institutions unlocked
      notifier.toggleInstitutionCourseLock(
        byRole: AdminRole.superAdmin,
        institutionId: 'inst-1',
        canAddCourses: false,
      );

      final st = container.read(admissionsProvider);
      final rows = AdmissionExportService.buildInstitutionCourseRows(
        institutions: st.institutions,
        courses: st.courses,
      );
      expect(
        rows.where((r) => r.shortCode == 'MSET' && r.courseLockStatus == 'Locked').length,
        3,
      );
      expect(
        rows.any((r) => r.shortCode == 'MUMC' && r.courseLockStatus == 'Unlocked'),
        isTrue,
      );

      final csv = AdmissionExportService.buildInstitutionCoursesCsvString(
        institutions: st.institutions,
        courses: st.courses,
      );
      expect(csv, contains('Institution Name'));
      expect(csv, contains('Course Lock Status'));
      expect(csv, contains('MKC School of Engineering & Tech'));
      expect(csv, contains('B.Tech Computer Science & AI'));
      expect(csv, contains('Locked'));
      expect(csv, contains('Unlocked'));
      expect(csv, contains('Locked Courses,3'));

      final xlsx = AdmissionExportService.buildInstitutionCoursesExcelBytes(
        institutions: st.institutions,
        courses: st.courses,
      );
      expect(xlsx.length, greaterThan(500));

      final pdf = await AdmissionExportService.buildInstitutionCoursesPdfBytes(
        institutions: st.institutions,
        courses: st.courses,
        downloadedBy: 'Dr. Tariq Al-Mansoor',
      );
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
      expect(pdf.length, greaterThan(1500));

      final singleInstPdf =
          await AdmissionExportService.buildInstitutionCoursesPdfBytes(
        institutions: [st.institutions.first],
        courses: st.coursesForInstitution(st.institutions.first.id),
        downloadedBy: 'Dr. Tariq Al-Mansoor',
      );
      expect(ascii.decode(singleInstPdf.take(5).toList()), '%PDF-');
      expect(singleInstPdf.length, greaterThan(1000));
    },
  );

  testWidgets(
    'Super Admin Institutions provides all-institutions and per-institution Download sheets',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institutions').first);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('download_all_institutions_courses')),
      );
      await tester.pumpAndSettle();
      expect(find.text('DOWNLOAD INSTITUTIONS & COURSES'), findsOneWidget);
      expect(
        find.textContaining('Locked/Unlocked status.'),
        findsOneWidget,
      );
      expect(find.text('PDF'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('download_inst_inst-1')));
      await tester.pumpAndSettle();
      expect(find.text('DOWNLOAD INSTITUTIONS & COURSES'), findsOneWidget);
      expect(
        find.text('Export MKC School of Engineering & Tech (3 courses & lock status).'),
        findsOneWidget,
      );
    },
  );

  test(
    'All Institution Report builds total enquiries, on processing, declined, and institution/course breakdown',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final st = container.read(admissionsProvider);

      final reportData = AdmissionExportService.buildAllInstitutionReportData(
        institutions: st.institutions,
        courses: st.courses,
        records: st.records,
      );
      expect(reportData.totalEnquiries, st.records.length);
      expect(
        reportData.completed + reportData.onProcessing + reportData.declined,
        reportData.totalEnquiries,
      );
      expect(reportData.institutionRows, hasLength(st.institutions.length));
      expect(reportData.courseRows.length, greaterThanOrEqualTo(st.courses.length));

      final sumCourseTotal = reportData.courseRows.fold<int>(
        0,
        (acc, r) => acc + r.totalEnquiries,
      );
      expect(sumCourseTotal, reportData.totalEnquiries);

      final csv = AdmissionExportService.buildAllInstitutionReportCsvString(
        institutions: st.institutions,
        courses: st.courses,
        records: st.records,
      );
      expect(csv, contains('Total Enquiries,${reportData.totalEnquiries}'));
      expect(csv, contains('On Processing,${reportData.onProcessing}'));
      expect(csv, contains('Declined,${reportData.declined}'));
      expect(csv, contains('Institution Name'));
      expect(csv, contains('Course'));
      expect(csv, contains('Total Enquiry'));
      expect(csv, contains('Completed'));

      final xlsx = AdmissionExportService.buildAllInstitutionReportExcelBytes(
        institutions: st.institutions,
        courses: st.courses,
        records: st.records,
      );
      expect(xlsx.length, greaterThan(500));

      final pdf = await AdmissionExportService.buildAllInstitutionReportPdfBytes(
        institutions: st.institutions,
        courses: st.courses,
        records: st.records,
        downloadedBy: 'Dr. Tariq Al-Mansoor',
      );
      expect(ascii.decode(pdf.take(5).toList()), '%PDF-');
      expect(pdf.length, greaterThan(1000));
    },
  );

  testWidgets(
    'MKC Central Reports Institution-Wise card provides Download Report button for All Institution Report',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      final downloadBtn =
          find.byKey(const Key('download_all_institution_report'));
      await tester.ensureVisible(downloadBtn);
      await tester.pumpAndSettle();
      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      expect(find.text('DOWNLOAD ALL INSTITUTION REPORT'), findsOneWidget);
      expect(
        find.textContaining('total enquiry, completed, on processing & declined'),
        findsOneWidget,
      );
      expect(find.text('PDF'), findsOneWidget);
    },
  );

  test(
    'Central Export All Records and Admission Admin hierarchy build structured PDF, CSV, and Excel outputs',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);

      // Add a second Admission Admin with zero records to verify multi-admin counts cleanly
      notifier.addAdmissionAdmin(
        byRole: AdminRole.superAdmin,
        name: 'Zainab Khalid',
        email: 'zainab.adm@mkc.edu',
        phoneNumber: '+91 98470 55511',
        password: r'Zainab@26',
      );
      final st = container.read(admissionsProvider);

      // 1. Export All Records structured PDF (total enquiry & status + total institutions + institution names + per-institution course tables)
      expect(
        st.courses.any((c) => c.name == 'Secondary School (Grade 8 - 10)'),
        isTrue,
      );
      expect(
        st.courses.any((c) => c.name.contains('\u2013')),
        isFalse,
      );
      final allInstCsv =
          AdmissionExportService.buildAllInstitutionReportCsvString(
        institutions: st.institutions,
        courses: st.courses,
        records: st.records,
      );
      expect(allInstCsv, contains('Secondary School (Grade 8 - 10)'));
      expect(allInstCsv, contains('Upper Primary (Grade 5 - 7)'));
      expect(allInstCsv, contains('Lower Primary (Grade 1 - 4)'));
      expect(allInstCsv.contains('\u2013'), isFalse);

      final allRecordsPdf = await AdmissionExportService.buildPdfBytes(
        records: st.records,
        downloadedBy: 'Dr. Tariq Al-Mansoor',
        institutions: st.institutions,
        courses: st.courses,
      );
      expect(ascii.decode(allRecordsPdf.take(5).toList()), '%PDF-');
      expect(allRecordsPdf.length, greaterThan(2000));

      // 2. Admission Admin hierarchy PDF, CSV, Excel
      final adminHierarchyPdf = await AdmissionExportService.buildPdfBytes(
        records: st.records,
        downloadedBy: 'Dr. Tariq Al-Mansoor',
        includeAdmissionAdminBreakdown: true,
        institutions: st.institutions,
        courses: st.courses,
        admissionAdmins: st.admissionAdmins,
      );
      expect(ascii.decode(adminHierarchyPdf.take(5).toList()), '%PDF-');
      expect(adminHierarchyPdf.length, greaterThan(2000));

      final adminCsv =
          AdmissionExportService.buildAdmissionAdminHierarchyCsvString(
        records: st.records,
        admissionAdmins: st.admissionAdmins,
      );
      expect(adminCsv, contains('Total Admission Admins,2'));
      expect(adminCsv, contains('Table 01: Admission Admin Summary'));
      expect(adminCsv, contains('Name of Admin'));
      expect(adminCsv, contains('Total Completed'));
      expect(adminCsv, contains('In Process'));
      expect(adminCsv, contains('Table 02: Admin-Wise Institution Enquiries'));
      expect(adminCsv, contains('Amina Farooq'));
      expect(adminCsv, contains('Zainab Khalid'));
      expect(adminCsv, contains('Total Institutions For Admin'));
      expect(adminCsv, contains('MKC School of Engineering & Tech'));
      expect(adminCsv, contains('MKC-2026-01042'));
      expect(adminCsv, isNot(contains('admissions@mkc.edu')));
      expect(adminCsv, isNot(contains('zainab@mkc.edu')));

      final adminXlsx =
          AdmissionExportService.buildAdmissionAdminHierarchyExcelBytes(
        records: st.records,
        admissionAdmins: st.admissionAdmins,
      );
      expect(adminXlsx.length, greaterThan(500));
    },
  );

  testWidgets(
    'MKC Central Reports Export All Records CTA opens structured download sheet',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Export All Records'));
      await tester.pumpAndSettle();

      expect(find.text('DOWNLOAD'), findsOneWidget);
      expect(find.text('Excel'), findsOneWidget);
      expect(find.text('CSV'), findsOneWidget);
      expect(find.text('Sheets'), findsOneWidget);
      expect(find.text('PDF'), findsOneWidget);
      expect(find.textContaining('Universal comma-separated'), findsNothing);
    },
  );

  test(
    'ReportDateFilter matches All, Today, Yesterday, This Week, This Month, Select Month, and From-To Date',
    () {
      // Thursday 2026-12-03 10:00
      final refNow = DateTime(2026, 12, 3, 10, 0);
      final todayRec = DateTime(2026, 12, 3, 8, 30);
      final yesterdayRec = DateTime(2026, 12, 2, 16, 0);
      final thisWeekMonRec = DateTime(2026, 11, 30, 12, 0); // Monday of same ISO week
      final earlierThisMonthRec = DateTime(2026, 12, 1, 9, 0);
      final prevMonthRec = DateTime(2026, 11, 15, 14, 0);

      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.all)
            .matches(prevMonthRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.today)
            .matches(todayRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.today)
            .matches(yesterdayRec, referenceNow: refNow),
        isFalse,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.yesterday)
            .matches(yesterdayRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.thisWeek)
            .matches(thisWeekMonRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.thisWeek)
            .matches(prevMonthRec, referenceNow: refNow),
        isFalse,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.thisMonth)
            .matches(earlierThisMonthRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        const ReportDateFilter(preset: ReportDateFilterPreset.thisMonth)
            .matches(prevMonthRec, referenceNow: refNow),
        isFalse,
      );
      expect(
        const ReportDateFilter(
          preset: ReportDateFilterPreset.selectMonth,
          selectedMonth: 11,
          selectedYear: 2026,
        ).matches(prevMonthRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        ReportDateFilter(
          preset: ReportDateFilterPreset.fromToDate,
          fromDate: DateTime(2026, 11, 10),
          toDate: DateTime(2026, 11, 20),
        ).matches(prevMonthRec, referenceNow: refNow),
        isTrue,
      );
      expect(
        ReportDateFilter(
          preset: ReportDateFilterPreset.fromToDate,
          fromDate: DateTime(2026, 11, 10),
          toDate: DateTime(2026, 11, 20),
        ).matches(todayRec, referenceNow: refNow),
        isFalse,
      );
    },
  );

  testWidgets(
    'MKC Central Reports provides three independent Filter buttons with Today, Yesterday, From-To, This Week, This Month, and Select Month',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Super Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      // 1) Open Filter for Export All Records -> apply Today
      await tester.tap(find.byKey(const Key('filter_export_all_records')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Export All Records'), findsOneWidget);
      for (final label in [
        'All',
        'Today',
        'Yesterday',
        'From Date - To Date',
        'This Week',
        'This Month',
        'Select Month',
      ]) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }
      await tester.tap(find.widgetWithText(ChoiceChip, 'Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filter'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('filter_export_all_records')),
          matching: find.text('Filter: Today'),
        ),
        findsOneWidget,
      );
      // Other two filter buttons remain independent ("Filter")
      expect(
        find.descendant(
          of: find.byKey(const Key('filter_download_report')),
          matching: find.text('Filter'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('filter_export_admin_report')),
          matching: find.text('Filter'),
        ),
        findsOneWidget,
      );

      // 2) Open Filter for Download Report -> choose Yesterday
      await tester.ensureVisible(find.byKey(const Key('filter_download_report')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter_download_report')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Download Report'), findsOneWidget);
      await tester.tap(find.text('Yesterday'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filter'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('filter_download_report')),
          matching: find.text('Filter: Yesterday'),
        ),
        findsOneWidget,
      );

      // 3) Open Filter for Export Admin Report -> pick Select Month & From-To controls cleanly
      await tester.ensureVisible(find.byKey(const Key('filter_export_admin_report')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter_export_admin_report')));
      await tester.pumpAndSettle();
      expect(find.text('Filter Export Admin Report'), findsOneWidget);
      await tester.tap(find.text('From Date - To Date'));
      await tester.pumpAndSettle();
      expect(find.textContaining('From: '), findsOneWidget);
      expect(find.textContaining('To: '), findsOneWidget);

      await tester.tap(find.text('Select Month'));
      await tester.pumpAndSettle();
      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Year'), findsOneWidget);
      await tester.tap(find.text('Apply Filter'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('filter_export_admin_report')),
          matching: find.textContaining('Filter: '),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Institution Admin Home and Daily Processing Notifications provide Call and Comment options',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institution Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      // Home dashboard Processing Admissions & Recent Admissions include Call + Comment actions
      expect(find.text('Call'), findsAtLeastNWidgets(2));
      expect(find.text('Comment'), findsAtLeastNWidgets(2));

      // Open Daily Processing Notifications -> shows both Call and Comment Reason
      await tester.ensureVisible(find.text('Comment Now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comment Now'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Processing Notifications'), findsOneWidget);
      expect(find.text('Comment Reason'), findsAtLeastNWidgets(1));
      expect(find.text('Call'), findsAtLeastNWidgets(3));

      // Close sheet and open an Admission Detail screen -> Call Institution is removed
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enquiries'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Muhammed Anas K.').first);
      await tester.pumpAndSettle();

      expect(find.text('Location & Institution Details'), findsOneWidget);
      expect(find.text('Call Student'), findsOneWidget);
      expect(find.text('Call Institution'), findsNothing);
    },
  );

  testWidgets(
    'Institution Admin Reports provides date Filter for downloading reports',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Institution Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('institution_reports_filter')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('institution_reports_filter')));
      await tester.pumpAndSettle();
      expect(find.text('Filter MSET Report Export'), findsOneWidget);
      for (final label in [
        'All',
        'Today',
        'Yesterday',
        'From Date - To Date',
        'This Week',
        'This Month',
        'Select Month',
      ]) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }

      await tester.tap(find.widgetWithText(ChoiceChip, 'Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply Filter'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('institution_reports_filter')),
          matching: find.text('Filter: Today'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Export All Records'));
      await tester.pumpAndSettle();
      expect(find.textContaining('matching Today'), findsOneWidget);
    },
  );

  testWidgets(
    'Admission Admin mobile Comment Now stacks student name cleanly above Call and Comment Reason buttons',
    (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const ProviderScope(child: MkcAdmissionApp()));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Admission Admin'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Admission Admin'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Login'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Login'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Comment Now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Comment Now'));
      await tester.pumpAndSettle();

      expect(find.text('Daily Processing Notifications'), findsOneWidget);
      final nameFinder = find.text('Muhammed Anas K. (MKC-2026-01042)').last;
      final reasonFinder = find.text('Comment Reason').first;
      expect(nameFinder, findsOneWidget);
      expect(
        tester.getTopLeft(reasonFinder).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(nameFinder).dy),
      );
    },
  );
}
