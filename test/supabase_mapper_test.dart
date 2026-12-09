import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mkc_admission/core/data/india_locations.dart';
import 'package:mkc_admission/core/models/admin_role.dart';
import 'package:mkc_admission/core/models/admission_models.dart';
import 'package:mkc_admission/core/router/app_router.dart';
import 'package:mkc_admission/core/services/supabase_service.dart';
import 'package:mkc_admission/core/state/admissions_provider.dart';
import 'package:mkc_admission/core/state/auth_provider.dart';
import 'package:mkc_admission/core/widgets/status_badge.dart';
import 'package:mkc_admission/features/admission_admin/presentation/admission_admin_shell.dart';
import 'package:mkc_admission/features/admission_admin/presentation/admission_dashboard_screen.dart';
import 'package:mkc_admission/features/admission_admin/presentation/admission_records_screen.dart';
import 'package:mkc_admission/features/institution_admin/presentation/institution_applications_screen.dart';
import 'package:mkc_admission/features/institution_admin/presentation/institution_dashboard_screen.dart';
import 'package:mkc_admission/features/super_admin/presentation/super_admissions_screen.dart';

void main() {
  test('MkcSupabaseService stays disabled when not initialized in tests', () {
    expect(MkcSupabaseService.isEnabled, isFalse);
    expect(MkcSupabaseService.client, isNull);
  });

  test('Enum mappers round-trip roles, statuses, and education categories', () {
    for (final role in AdminRole.values) {
      expect(
        MkcSupabaseService.roleFromDb(MkcSupabaseService.roleToDb(role)),
        role,
      );
    }
    for (final status in AdmissionStatus.values) {
      expect(
        MkcSupabaseService.statusFromDb(MkcSupabaseService.statusToDb(status)),
        status,
      );
    }
    for (final cat in EducationCategory.values) {
      expect(
        MkcSupabaseService.categoryFromDb(
          MkcSupabaseService.categoryToDb(cat),
        ),
        cat,
      );
    }
  });

  test('Row deserializers map Supabase rows accurately to domain models', () {
    final inst = MkcSupabaseService.institutionFromRow({
      'id': 'inst-1',
      'name': 'MKC School of Engineering & Tech',
      'short_code': 'MSET',
      'contact_phone': '+91 495 296 1101',
      'email': 'eng.admin@mkc.edu',
      'crest_color': const Color(0xFF315EFB).toARGB32(),
      'is_active': true,
      'can_add_courses': false,
    });
    expect(inst.id, 'inst-1');
    expect(inst.shortCode, 'MSET');
    expect(inst.canAddCourses, isFalse);
    expect(inst.crestColor.toARGB32(), const Color(0xFF315EFB).toARGB32());

    final course = MkcSupabaseService.courseFromRow({
      'id': 'c-9',
      'institution_id': 'inst-5',
      'code': 'HS-SCI',
      'name': 'Plus Two Science',
      'category': 'higherSecondary',
      'enquiries_open': true,
    });
    expect(course.category, EducationCategory.higherSecondary);
    expect(course.enquiriesOpen, isTrue);

    final record = MkcSupabaseService.admissionFromRow(
      {
        'id': 'adm-rec-1',
        'admission_id': 'MKC-2026-01042',
        'student_name': 'Muhammed Anas K.',
        'state': 'Kerala',
        'district': 'Kozhikode',
        'place': 'Kaithapoyil',
        'pin_code': '673586',
        'phone_number': '+91 98951 44210',
        'education_category': 'ug',
        'course_name': 'B.Tech Computer Science & AI',
        'institution_id': 'inst-1',
        'institution_name': 'MKC School of Engineering & Tech',
        'institution_phone': '+91 495 296 1101',
        'handled_by_id': 'adm-1',
        'handled_by_name': 'Amina Farooq',
        'status': 'processing',
        'hidden_from_admission_admin': false,
        'hidden_from_institution_admin': true,
        'created_at': '2026-12-08T04:00:00Z',
      },
      history: const [],
      comments: const [],
    );
    expect(record.admissionId, 'MKC-2026-01042');
    expect(record.hiddenFromInstitutionAdmin, isTrue);
    expect(record.isVisibleTo(AdminRole.institutionAdmin), isFalse);
    expect(record.isVisibleTo(AdminRole.admissionAdmin), isTrue);
  });

  test('Removing an Admission Admin or Institution preserves all enquiry data', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(admissionsProvider.notifier);

    final initialCount = container.read(admissionsProvider).records.length;

    final addedAdmin = notifier.addAdmissionAdmin(
      byRole: AdminRole.superAdmin,
      name: 'Temp Counselor',
      email: 'temp.counselor@mkc.edu',
      phoneNumber: '+91 98470 55555',
      password: r'Temp@2026',
    )!;
    final addedInst = notifier.addInstitution(
      byRole: AdminRole.superAdmin,
      name: 'Temp Academy',
      shortCode: 'TMP',
      contactPhone: '+91 495 296 9999',
      email: 'tmp@mkc.edu',
      password: r'Temp@2026',
    )!;

    final entered = notifier.addAdmission(
      studentName: 'Preserved Student',
      stateName: 'Kerala',
      district: 'Kozhikode',
      place: 'Kaithapoyil',
      pinCode: '673586',
      phoneNumber: '+91 98950 11223',
      educationCategory: EducationCategory.ug,
      courseName: 'B.Sc Computer Science',
      institution: addedInst,
      handledById: addedAdmin.id,
      handledByName: addedAdmin.name,
    );

    expect(
      notifier.deleteAdmissionAdmin(
        byRole: AdminRole.superAdmin,
        adminId: addedAdmin.id,
      ),
      isTrue,
    );
    expect(
      notifier.deleteInstitution(
        byRole: AdminRole.superAdmin,
        institutionId: addedInst.id,
      ),
      isTrue,
    );

    final remainingRecords = container.read(admissionsProvider).records;
    expect(remainingRecords.length, initialCount + 1);
    final preserved = remainingRecords.firstWhere(
      (r) => r.admissionId == entered.admissionId,
    );
    expect(preserved.studentName, 'Preserved Student');
    expect(preserved.institutionName, 'Temp Academy');
    expect(preserved.handledByName, 'Temp Counselor');
  });

  test('Super Admin can update phone number and details of all admin types', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container.read(admissionsProvider.notifier);

    final adm = notifier.addAdmissionAdmin(
      byRole: AdminRole.superAdmin,
      name: 'Initial Adm',
      email: 'adm.initial@mkc.edu',
      phoneNumber: '+91 90000 00001',
      password: r'Init@2026',
    )!;
    final inst = notifier.addInstitution(
      byRole: AdminRole.superAdmin,
      name: 'Initial College',
      shortCode: 'INC',
      contactPhone: '+91 495 000 0001',
      email: 'inc@mkc.edu',
      password: r'Init@2026',
    )!;
    final supId = container.read(admissionsProvider).superAdmins.first.id;

    // Non-Super Admin cannot edit details
    expect(
      notifier.updateAdmissionAdminDetails(
        byRole: AdminRole.admissionAdmin,
        adminId: adm.id,
        name: 'Blocked',
        email: 'blocked@mkc.edu',
        phoneNumber: '+91 99999 00000',
      ),
      isFalse,
    );

    // Super Admin edits Admission Admin, Super Admin, and Institution Admin
    expect(
      notifier.updateAdmissionAdminDetails(
        byRole: AdminRole.superAdmin,
        adminId: adm.id,
        name: 'Updated Adm',
        email: 'adm.updated@mkc.edu',
        phoneNumber: '+91 98470 77777',
      ),
      isTrue,
    );
    expect(
      notifier.updateSuperAdminDetails(
        byRole: AdminRole.superAdmin,
        superAdminId: supId,
        name: 'Updated Super',
        email: 'admission@markazknowledgecity.com',
        phoneNumber: '+91 98470 88888',
      ),
      isTrue,
    );
    expect(
      notifier.updateInstitutionDetails(
        byRole: AdminRole.superAdmin,
        institutionId: inst.id,
        name: 'Updated College',
        shortCode: 'UPC',
        contactPhone: '+91 495 296 9999',
        email: 'upc@mkc.edu',
      ),
      isTrue,
    );

    final nextState = container.read(admissionsProvider);
    final updatedAdm =
        nextState.admissionAdmins.firstWhere((a) => a.id == adm.id);
    final updatedSup =
        nextState.superAdmins.firstWhere((s) => s.id == supId);
    final updatedInst =
        nextState.institutions.firstWhere((i) => i.id == inst.id);

    expect(updatedAdm.name, 'Updated Adm');
    expect(updatedAdm.email, 'adm.updated@mkc.edu');
    expect(updatedAdm.phoneNumber, '+91 98470 77777');
    expect(updatedSup.name, 'Updated Super');
    expect(updatedSup.phoneNumber, '+91 98470 88888');
    expect(updatedInst.name, 'Updated College');
    expect(updatedInst.shortCode, 'UPC');
    expect(updatedInst.contactPhone, '+91 495 296 9999');
    expect(updatedInst.email, 'upc@mkc.edu');
  });

  test('Institution Admin signs in by email alone and resolves institution logo and name after login', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final err = container.read(authSessionProvider.notifier).signIn(
          role: AdminRole.institutionAdmin,
          email: 'eng.admin@mkc.edu',
          password: r'MKC@2026',
        );
    expect(err, isNull);

    final session = container.read(authSessionProvider);
    expect(session, isNotNull);
    expect(session!.displayName, 'MKC School of Engineering & Tech');
    expect(session.institution?.shortCode, 'MSET');
  });

  testWidgets('AccessStatusBadge renders Access Enabled and Access Disabled indicators', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AccessStatusBadge(enabled: true),
              AccessStatusBadge(enabled: false, compact: true),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Access Enabled'), findsOneWidget);
    expect(find.text('Access Disabled'), findsOneWidget);
  });

  testWidgets('Navigating to /home without a session redirects to /portal cleanly', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final router = ref.watch(appRouterProvider);
            return MaterialApp.router(routerConfig: router);
          },
        ),
      ),
    );
    container.read(appRouterProvider).go('/home');
    await tester.pumpAndSettle();

    expect(find.textContaining('Session expired'), findsNothing);
    expect(find.textContaining('Choose Your'), findsOneWidget);
  });

  testWidgets('Hidden records preserve total & status counts on dashboards and show masked notice in records', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    // Hide MKC-2026-01042 (Muhammed Anas K., MSET inst-1, processing) from both
    container.read(admissionsProvider.notifier).setAdmissionVisibility(
          byRole: AdminRole.superAdmin,
          admissionId: 'MKC-2026-01042',
          hideFromAdmissionAdmin: true,
          hideFromInstitutionAdmin: true,
        );

    final totalAll = container.read(admissionsProvider).records.length;

    // 1. Admission Admin Dashboard keeps total entered count & status counts, while Records shows masked placeholder
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: AdmissionDashboardScreen(
              onQuickAdd: () {},
              onOpenRecords: ({status, datePreset = DateFilterPreset.all}) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('$totalAll'), findsOneWidget);
    expect(find.text('Muhammed Anas K.'), findsNothing);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: AdmissionRecordsScreen()),
        ),
      ),
    );
    expect(find.text('This data has been hidden by the Super Admin'), findsOneWidget);
    expect(find.text('MKC-2026-01042'), findsOneWidget);
    expect(find.text('Muhammed Anas K.'), findsNothing);

    // 2. Institution Admin Dashboard keeps total assigned count & status counts, while Applications shows masked placeholder
    container.read(authSessionProvider.notifier).signIn(
          role: AdminRole.institutionAdmin,
          email: 'eng.admin@mkc.edu',
          password: r'MKC@2026',
        );
    final instTotal = container
        .read(admissionsProvider)
        .records
        .where((r) => r.institutionId == 'inst-1')
        .length;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: InstitutionDashboardScreen(
              onOpenCourses: () {},
              onOpenSettings: () {},
              onOpenApplications: ({status, datePreset = DateFilterPreset.all}) {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('Total Assigned'), findsOneWidget);
    expect(find.text('Pending Review'), findsOneWidget);
    expect(find.text('$instTotal'), findsAtLeastNWidgets(1));
    expect(find.text('Muhammed Anas K.'), findsNothing);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: InstitutionApplicationsScreen()),
        ),
      ),
    );
    expect(find.text('This data has been hidden by the Super Admin'), findsOneWidget);
    expect(find.text('MKC-2026-01042'), findsOneWidget);
    expect(find.text('Muhammed Anas K.'), findsNothing);
  });

  testWidgets(
    'Only Super Admin can delete admission enquiries from SuperAdmissionsScreen',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(admissionsProvider.notifier);

      // Non-Super Admins are strictly blocked from deleting admissions
      expect(
        notifier.deleteAdmission(
          byRole: AdminRole.admissionAdmin,
          admissionId: 'MKC-2026-01042',
        ),
        isFalse,
      );
      expect(
        notifier.deleteAdmission(
          byRole: AdminRole.institutionAdmin,
          admissionId: 'MKC-2026-01042',
        ),
        isFalse,
      );
      expect(
        container
            .read(admissionsProvider)
            .records
            .any((r) => r.admissionId == 'MKC-2026-01042'),
        isTrue,
      );

      // Render SuperAdmissionsScreen and confirm deleting MKC-2026-01042
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(body: SuperAdmissionsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MKC-2026-01042'), findsOneWidget);
      expect(find.text('Delete'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Admission Enquiry?'), findsOneWidget);

      await tester.tap(find.text('Delete Enquiry'));
      await tester.pumpAndSettle();

      expect(find.text('MKC-2026-01042'), findsNothing);
      expect(
        container
            .read(admissionsProvider)
            .records
            .any((r) => r.admissionId == 'MKC-2026-01042'),
        isFalse,
      );
    },
  );

  testWidgets(
    'Admission Admin PIN auto-fills State & District, allows manual editing, and returns to Dashboard after submit',
    (tester) async {
      // Check expanded Indian PIN prefix lookups
      final mpm = lookupIndianPin('676121');
      expect(mpm?.state, 'Kerala');
      expect(mpm?.district, 'Malappuram');
      final tcr = lookupIndianPin('680001');
      expect(tcr?.state, 'Kerala');
      expect(tcr?.district, 'Thrissur');
      final ksd = lookupIndianPin('671121');
      expect(ksd?.state, 'Kerala');
      expect(ksd?.district, 'Kasaragod');
      final guj = lookupIndianPin('380015');
      expect(guj?.state, 'Gujarat');

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(authSessionProvider.notifier).signIn(
            role: AdminRole.admissionAdmin,
            email: 'admissions@mkc.edu',
            password: r'MKC@2026',
          );

      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: AdmissionAdminShell()),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Add Admission tab via Quick Add
      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();
      expect(find.text('New Admission Entry'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Enter full student name'),
        'Salman Faris',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '+91 98765 43210'),
        '9895667788',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, '673586 (auto-fills location when known)'),
        '676121',
      );
      await tester.pumpAndSettle();

      // Auto-filled State & District appear inside the editable fields
      expect(find.textContaining('PIN matched: Malappuram, Kerala'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Kerala'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Malappuram'), findsOneWidget);

      // Admin can also manually edit District and State
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kerala'),
        'Tamil Nadu',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Malappuram'),
        'Nilgiris',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. Kaithapoyil'),
        'Gudalur',
      );

      await tester.ensureVisible(find.text('Save Admission'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Admission'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Returned automatically to Dashboard
      expect(find.text('Total Entered'), findsOneWidget);
      expect(find.text('Daily Admissions'), findsOneWidget);

      final saved = container
          .read(admissionsProvider)
          .records
          .firstWhere((r) => r.studentName == 'Salman Faris');
      expect(saved.state, 'Tamil Nadu');
      expect(saved.district, 'Nilgiris');
      expect(saved.place, 'Gudalur');
    },
  );
}
