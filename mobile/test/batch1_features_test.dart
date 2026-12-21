import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/core/utils/issue_draft_storage.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/data/repositories/kendala_repository.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/dashboard/dashboard_screen.dart';
import 'package:mobile/views/issues/issue_wizard_screen.dart';
import 'package:mobile/views/issues/issues_list_screen.dart';
import 'package:mobile/views/shell/main_shell.dart';
import 'package:mobile/views/widgets/filter_bottom_sheet.dart';
import 'package:mobile/views/widgets/notification_bell_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthNotifier extends AuthNotifier {
  final User? initialUser;
  _MockAuthNotifier([this.initialUser]);

  @override
  AuthState build() => AuthState(
        isAuthenticated: initialUser != null,
        user: initialUser,
      );

  @override
  Future<void> checkInitialAuth() async {}
}

class _SpyRepository extends KendalaRepository {
  dynamic lastAssignedTo;
  String? lastSortBy;
  String? lastOrder;
  int getIssuesCalls = 0;

  _SpyRepository() : super(apiClient: ApiClient());

  @override
  Future<Map<String, dynamic>> getIssues({
    String? search,
    String? status,
    String? prioritas,
    int? categoryId,
    dynamic assignedTo,
    String? from,
    String? to,
    bool? isArchived,
    bool? isOverdue,
    String sortBy = 'created_at',
    String order = 'desc',
    int page = 1,
    int limit = 20,
  }) async {
    getIssuesCalls++;
    lastAssignedTo = assignedTo;
    lastSortBy = sortBy;
    lastOrder = order;
    return {
      'items': <OrderIssue>[],
      'total': 0,
      'page': page,
      'limit': limit,
      'total_pages': 1,
    };
  }
}

void main() {
  final testUser = User(
    id: 1,
    nama: 'Sonny Pratama',
    email: 'sonny@kendalaku.com',
    role: 'admin',
  );

  final sampleOrder = Order(
    id: 501,
    kodePesanan: 'ORD-202612-001',
    namaPelanggan: 'PT Maju Jaya',
    produk: 'Kopi Arabika',
    jumlah: 3,
  );

  final sampleCategory = ProblemCategory(
    id: 10,
    nama: 'Kerusakan Kemasan',
    warnaHex: '#10B981',
    ikon: 'broken_image',
    tenggatJam: 24,
    aktif: true,
  );

  final overdueIssue = OrderIssue(
    id: 301,
    orderId: 501,
    categoryId: 10,
    kodeKendala: 'KDL-202612-0301',
    judul: 'Paket melewati batas kirim',
    deskripsi: 'Terlambat 5 jam.',
    status: 'baru',
    prioritas: 'kritis',
    tenggatAt: DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
    isOverdue: true,
    assignedTo: 1,
    isArchived: false,
    createdBy: 1,
    createdAt: DateTime.now().subtract(const Duration(hours: 10)).toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    kodePesanan: 'ORD-202612-001',
    namaPelanggan: 'PT Maju Jaya',
    produkPesanan: 'Kopi Arabika',
    categoryNama: 'Kerusakan Kemasan',
    categoryWarnaHex: '#10B981',
    categoryIkon: 'broken_image',
    assignedNama: 'Sonny Pratama',
    createdByNama: 'Sonny Pratama',
  );

  final dueSoonIssue = OrderIssue(
    id: 302,
    orderId: 501,
    categoryId: 10,
    kodeKendala: 'KDL-202612-0302',
    judul: 'Paket mendekati tenggat 24 jam',
    deskripsi: 'Sisa 4 jam.',
    status: 'sedang_diproses',
    prioritas: 'tinggi',
    tenggatAt: DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
    isOverdue: false,
    assignedTo: 1,
    isArchived: false,
    createdBy: 1,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    kodePesanan: 'ORD-202612-001',
    namaPelanggan: 'PT Maju Jaya',
    produkPesanan: 'Kopi Arabika',
    categoryNama: 'Kerusakan Kemasan',
    categoryWarnaHex: '#10B981',
    categoryIkon: 'broken_image',
    assignedNama: 'Sonny Pratama',
    createdByNama: 'Sonny Pratama',
  );

  group('Batch 1 Widget Tests: Filter Petugas + Sort', () {
    testWidgets('FilterBottomSheet & IssuesListScreen mengirim parameter assigned_to dan sort_by/order ke repository serta tampil sebagai chip aktif', (tester) async {
      final spyRepo = _SpyRepository();
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
            repositoryProvider.overrideWithValue(spyRepo),
            categoriesProvider.overrideWith((ref) async => [sampleCategory]),
            usersListProvider.overrideWith((ref) async => [testUser]),
          ],
          child: MaterialApp(
            theme: AppTheme.courtsideLightTheme,
            home: const IssuesListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Awal: default created_at desc
      expect(spyRepo.lastSortBy, 'created_at');
      expect(spyRepo.lastOrder, 'desc');
      expect(spyRepo.lastAssignedTo, isNull);

      // Buka FilterBottomSheet
      await tester.tap(find.byIcon(Icons.tune_rounded).first);
      await tester.pumpAndSettle();
      expect(find.byType(FilterBottomSheet), findsOneWidget);

      // Pilih Petugas = Belum Ditugaskan
      final assignedDropdown = find.byKey(const Key('filter_assigned_dropdown'));
      await tester.ensureVisible(assignedDropdown);
      await tester.tap(assignedDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Belum Ditugaskan').last);
      await tester.pumpAndSettle();

      // Pilih Urutkan = Prioritas tertinggi lalu toggle arah jadi Naik (asc)
      final sortDropdown = find.byKey(const Key('filter_sort_dropdown'));
      await tester.ensureVisible(sortDropdown);
      await tester.tap(sortDropdown);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prioritas tertinggi').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('filter_sort_order_toggle')));
      await tester.pumpAndSettle();

      // Terapkan Filter
      final applyBtn = find.text('Terapkan Filter');
      await tester.ensureVisible(applyBtn);
      await tester.tap(applyBtn);
      await tester.pumpAndSettle();

      expect(spyRepo.lastAssignedTo, 'unassigned');
      expect(spyRepo.lastSortBy, 'prioritas');
      expect(spyRepo.lastOrder, 'asc');
      expect(find.text('Petugas: Belum Ditugaskan'), findsOneWidget);
      expect(find.text('Urutkan: Prioritas (Naik)'), findsOneWidget);

      // Reset melalui chip Reset
      await tester.tap(find.byKey(const Key('active_filter_reset_chip')));
      await tester.pumpAndSettle();
      expect(spyRepo.lastAssignedTo, isNull);
      expect(spyRepo.lastSortBy, 'created_at');
      expect(spyRepo.lastOrder, 'desc');
    });
  });

  group('Batch 1 Widget Tests: Lonceng Notifikasi', () {
    testWidgets('Lonceng menampilkan jumlah badge terlambat+jatuh tempo, membuka panel, dan tap item navigasi ke detail', (tester) async {
      String? navigatedTo;
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final summary = DashboardSummary(
        total: 10,
        terlambat: 3,
        jatuhTempoSegera: 2,
        baru: 2,
        sedangDiproses: 3,
        menungguInformasi: 1,
        selesai: 4,
        ditolak: 0,
        rataRataWaktuJam: 3.0,
        persentaseSelesai: 40.0,
      );

      final router = GoRouter(
        initialLocation: '/dashboard',
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const MainShell(child: DashboardScreen()),
          ),
          GoRoute(
            path: '/issues/:id',
            builder: (context, state) {
              navigatedTo = state.uri.toString();
              return Scaffold(body: Text('Detail ${state.pathParameters['id']}'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
            dashboardSummaryProvider.overrideWith((ref) async => summary),
            dashboardCategoryStatsProvider.overrideWith((ref) async => []),
            dashboardTrendProvider.overrideWith((ref) async => []),
            overdueIssuesProvider.overrideWith((ref) async => [overdueIssue]),
            dueSoonIssuesProvider.overrideWith((ref) async => [dueSoonIssue]),
            issuesListProvider.overrideWith((ref) async => {'items': <OrderIssue>[], 'total': 0}),
          ],
          child: MaterialApp.router(
            theme: AppTheme.courtsideLightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Badge menampilkan 3 + 2 = 5
      expect(find.text('5'), findsOneWidget);

      // Tap lonceng di topbar
      await tester.tap(find.byKey(const Key('topbar_notification_bell')));
      await tester.pumpAndSettle();

      expect(find.byType(NotificationBellSheet), findsOneWidget);
      expect(find.text('Terlambat (1)'), findsOneWidget);
      expect(find.text('Segera jatuh tempo (24 jam) (1)'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NotificationBellSheet),
          matching: find.text('Paket melewati batas kirim'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NotificationBellSheet),
          matching: find.text('Paket mendekati tenggat 24 jam'),
        ),
        findsOneWidget,
      );

      // Tap item menuju detail
      await tester.tap(
        find.descendant(
          of: find.byType(NotificationBellSheet),
          matching: find.text('Paket melewati batas kirim'),
        ),
      );
      await tester.pumpAndSettle();
      expect(navigatedTo, '/issues/301');
    });

    testWidgets('Lonceng mobile (320dp, textScaler 1.3) sembunyikan badge saat 0 dan tampilkan empty state ramah', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final zeroSummary = DashboardSummary(
        total: 5,
        terlambat: 0,
        jatuhTempoSegera: 0,
        baru: 1,
        sedangDiproses: 2,
        menungguInformasi: 0,
        selesai: 2,
        ditolak: 0,
        rataRataWaktuJam: 2.0,
        persentaseSelesai: 40.0,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
            dashboardSummaryProvider.overrideWith((ref) async => zeroSummary),
            dashboardCategoryStatsProvider.overrideWith((ref) async => []),
            dashboardTrendProvider.overrideWith((ref) async => []),
            overdueIssuesProvider.overrideWith((ref) async => []),
            dueSoonIssuesProvider.overrideWith((ref) async => []),
            issuesListProvider.overrideWith((ref) async => {'items': <OrderIssue>[], 'total': 0}),
          ],
          child: MaterialApp(
            theme: AppTheme.courtsideDarkTheme,
            home: const MediaQuery(
              data: MediaQueryData(size: Size(320, 720), textScaler: TextScaler.linear(1.3)),
              child: DashboardScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final badge = tester.widget<Badge>(find.descendant(
        of: find.byKey(const Key('mobile_notification_bell')),
        matching: find.byType(Badge),
      ));
      expect(badge.isLabelVisible, isFalse);

      await tester.tap(find.byKey(const Key('mobile_notification_bell')));
      await tester.pumpAndSettle();

      expect(find.text('Semua Aman!'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Batch 1 Widget Tests: Draft Form Lapor Kendala', () {
    testWidgets('Draft tersimpan otomatis per user, tampilkan banner Lanjutkan draft?, dapat dilanjutkan maupun dibuang', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      Widget buildWizardForUser(User user) {
        return ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(user)),
            ordersProvider.overrideWith((ref) async => [sampleOrder]),
            categoriesProvider.overrideWith((ref) async => [sampleCategory]),
            usersListProvider.overrideWith((ref) async => [user]),
          ],
          child: MaterialApp(
            theme: AppTheme.courtsideLightTheme,
            home: const IssueWizardScreen(),
          ),
        );
      }

      // 1. Buka wizard user 1, pilih pesanan & isi judul -> tersimpan otomatis setelah debounce
      await tester.pumpWidget(buildWizardForUser(testUser));
      await tester.pumpAndSettle();

      await tester.tap(find.text('ORD-202612-001'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjutkan').first);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Draft Judul Kendala');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));

      final savedUser1 = await IssueDraftStorage.load(1);
      final savedUser2 = await IssueDraftStorage.load(2);
      expect(savedUser1, isNotNull);
      expect(savedUser1!['judul'], 'Draft Judul Kendala');
      expect(savedUser1['order_id'], 501);
      expect(savedUser2, isNull); // Terikat ke user id 1, tidak bocor ke user id 2

      // 2. Buka ulang wizard untuk user 1 -> banner Lanjutkan draft? tampil & bisa dilanjutkan
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(buildWizardForUser(testUser));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('wizard_draft_banner')), findsOneWidget);
      expect(find.text('Lanjutkan draft?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('draft_continue_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wizard_draft_banner')), findsNothing);

      // Verifikasi judul terpulihkan pada langkah 2
      await tester.tap(find.text('Lanjutkan').first);
      await tester.pumpAndSettle();
      expect(find.text('Draft Judul Kendala'), findsOneWidget);

      // 3. Buka ulang wizard untuk user 1 -> klik Buang menghapus draft
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(buildWizardForUser(testUser));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wizard_draft_banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('draft_discard_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('wizard_draft_banner')), findsNothing);
      expect(await IssueDraftStorage.load(1), isNull);
    });
  });
}
