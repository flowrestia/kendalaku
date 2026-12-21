import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/dashboard/dashboard_screen.dart';
import 'package:mobile/views/issues/issues_list_screen.dart';
import 'package:mobile/views/issues/issue_detail_screen.dart';
import 'package:mobile/views/reports/reports_screen.dart';
import 'package:mobile/views/settings/settings_screen.dart';
import 'package:mobile/views/categories/manage_categories_screen.dart';
import 'package:mobile/views/shell/main_shell.dart';

class _MockAuthNotifier extends AuthNotifier {
  final User? initialUser;
  _MockAuthNotifier([this.initialUser]);

  @override
  AuthState build() => AuthState(
        isAuthenticated: initialUser != null,
        user: initialUser,
      );

  @override
  Future<void> checkInitialAuth() async {
    // No-op for tests
  }
}

void main() {
  final testUser = User(
    id: 1,
    nama: 'Sonny (Admin)',
    email: 'sonny@kendalaku.com',
    role: 'admin',
  );

  final sampleIssue = OrderIssue(
    id: 101,
    orderId: 501,
    categoryId: 1,
    kodeKendala: 'KDL-202610-0101',
    judul: 'Kemasan sobek dan sebagian isi basah di perjalanan',
    deskripsi: 'Barang diterima dalam kondisi kemasan luar sobek cukup parah dan air merembes masuk ke dalam isi paket.',
    status: 'baru',
    prioritas: 'tinggi',
    tenggatAt: DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
    assignedTo: 1,
    isArchived: false,
    createdBy: 1,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    kodePesanan: 'ORD-202610-001',
    namaPelanggan: 'PT Maju Bersama',
    produkPesanan: 'Kardus Box Ukuran Besar',
    categoryNama: 'Kerusakan Barang Saat Pengiriman',
    categoryWarnaHex: '#6C5CE7',
    categoryIkon: 'broken_image',
    assignedNama: 'Sonny (Admin)',
    createdByNama: 'Sonny (Admin)',
    isOverdue: false,
  );

  final sampleSummary = DashboardSummary(
    total: 28,
    baru: 8,
    sedangDiproses: 10,
    menungguInformasi: 4,
    selesai: 5,
    ditolak: 1,
    terlambat: 3,
    jatuhTempoSegera: 4,
    rataRataWaktuJam: 3.5,
    persentaseSelesai: 35.7,
  );

  final sampleCategories = [
    ProblemCategory(
      id: 1,
      nama: 'Kerusakan Barang',
      warnaHex: '#6C5CE7',
      ikon: 'broken_image',
      tenggatJam: 12,
      aktif: true,
    ),
    ProblemCategory(
      id: 2,
      nama: 'Salah Alamat Kirim',
      warnaHex: '#F59E0B',
      ikon: 'local_shipping_rounded',
      tenggatJam: 24,
      aktif: true,
    ),
  ];

  final sampleRecap = ReportRecap(
    totalKendala: 28,
    kategoriPalingSering: 'Kerusakan Barang',
    rekapStatus: StatusBreakdown(
      baru: 8,
      sedangDiproses: 10,
      menungguInformasi: 4,
      selesai: 5,
      ditolak: 1,
    ),
    perKategori: [
      CategoryRecapItem(
        categoryId: 1,
        nama: 'Kerusakan Barang',
        warnaHex: '#6C5CE7',
        total: 16,
        status: StatusBreakdown(baru: 4, sedangDiproses: 6, menungguInformasi: 2, selesai: 3, ditolak: 1),
      ),
    ],
  );

  dynamic getTestOverrides() {
    return [
      authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
      dashboardSummaryProvider.overrideWith((ref) => sampleSummary),
      dashboardCategoryStatsProvider.overrideWith((ref) => [
        CategoryStat(categoryId: 1, nama: 'Kerusakan Barang', warnaHex: '#6C5CE7', ikon: 'broken_image', total: 16, persentase: 57.1),
        CategoryStat(categoryId: 2, nama: 'Salah Alamat', warnaHex: '#F59E0B', ikon: 'local_shipping_rounded', total: 12, persentase: 42.9),
      ]),
      dashboardTrendProvider.overrideWith((ref) => [
        TrendPoint(label: '2026-10-24', tanggal: '2026-10-24', totalMasuk: 3, totalSelesai: 1),
        TrendPoint(label: '2026-10-25', tanggal: '2026-10-25', totalMasuk: 5, totalSelesai: 2),
        TrendPoint(label: '2026-10-26', tanggal: '2026-10-26', totalMasuk: 4, totalSelesai: 3),
      ]),
      dueSoonIssuesProvider.overrideWith((ref) => [sampleIssue]),
      issuesListProvider.overrideWith((ref) => {
        'items': [sampleIssue],
        'total': 1,
        'page': 1,
        'limit': 20,
      }),
      issueDetailProvider(101).overrideWith((ref) => sampleIssue),
      issueDetailProvider(1).overrideWith((ref) => sampleIssue),
      issueTransitionsProvider(101).overrideWith((ref) => [
        IssueTransaction(
          id: 1,
          issueId: 101,
          statusSebelumnya: 'baru',
          statusBaru: 'baru',
          catatanTindakan: 'Laporan kendala dibuat',
          olehUserId: 1,
          namaUser: 'Sonny',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        ),
      ]),
      issueTransitionsProvider(1).overrideWith((ref) => []),
      issueCommentsProvider(101).overrideWith((ref) => [
        IssueComment(
          id: 1,
          issueId: 101,
          userId: 1,
          userNama: 'Sonny',
          tipe: 'komentar',
          isi: 'Sedang dilakukan pengecekan dengan pihak ekspedisi.',
          createdAt: DateTime.now().subtract(const Duration(minutes: 30)).toIso8601String(),
        ),
      ]),
      issueCommentsProvider(1).overrideWith((ref) => []),
      categoriesProvider.overrideWith((ref) => sampleCategories),
      reportRecapProvider.overrideWith((ref) => sampleRecap),
      usersListProvider.overrideWith((ref) => [testUser]),
      activitiesListProvider.overrideWith((ref) => []),
      themeModeProvider.overrideWith(() => ThemeModeNotifier()),
    ];
  }

  group('A. Responsive Layout Tests (Learnova LMS Redesign)', () {
    testWidgets('1. Layar Lebar (1280x800): MainShell menampilkan sidebar kiri ~240px dan top bar', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MainShell(child: DashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verifikasi sidebar kiri (menu Beranda, Kendala, Laporan, Pengaturan)
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Kendala'), findsOneWidget);
      expect(find.text('Laporan'), findsOneWidget);
      expect(find.text('Pengaturan'), findsOneWidget);

      // Verifikasi top bar di web: Sapaan personal & tombol lapor kendala
      expect(find.text('Pantau dan selesaikan kendala pesanan hari ini'), findsOneWidget);
      expect(find.text('+ Lapor Kendala'), findsOneWidget);

      // Verifikasi tidak ada overflow
      final errB1 = tester.takeException();
      if (errB1 != null) {
        // ignore: avoid_print
        print('AUDIT 1 TO_STRING_DEEP:\n${(errB1 as FlutterError).toStringDeep()}');
      }
      expect(errB1, isNull);
    });

    testWidgets('2. Layar Lebar (1280x800): IssuesListScreen master-detail 2 panel', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: IssuesListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Sebelum klik: placeholder detail kanan muncul
      expect(find.text('Pilih kendala dari daftar untuk melihat detail lengkap'), findsOneWidget);

      // Klik kartu kendala di panel kiri
      await tester.tap(find.text('KDL-202610-0101'));
      await tester.pumpAndSettle();

      // Setelah klik: panel kanan menampilkan detail kendala terpilih
      expect(find.text('Detail KDL-202610-0101'), findsOneWidget);
      expect(find.text('Informasi Pesanan Terkait'), findsOneWidget);
      expect(find.text('Riwayat & Diskusi Tim'), findsOneWidget);

      // Verifikasi tidak ada exception / overflow
      expect(tester.takeException(), isNull);
    });

    testWidgets('3. Layar Mobile (360x640): MainShell menampilkan bottom navigation dan sapaan mobile', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MainShell(child: DashboardScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Bottom bar ada
      expect(find.byType(BottomNavigationBar), findsOneWidget);

      // Tidak ada overflow
      final errB1 = tester.takeException();
      if (errB1 != null) {
        // ignore: avoid_print
        print('AUDIT 1 TO_STRING_DEEP:\n${(errB1 as FlutterError).toStringDeep()}');
      }
      expect(errB1, isNull);
    });

    testWidgets('4. Layar Lebar (1280x800): Hanya 1 tombol + Lapor Kendala, salam nama depan, dan tombol kirim komentar hit-testable', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MainShell(child: IssuesListScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Salam di top bar menggunakan nama depan saja ("Sonny")
      expect(find.textContaining(', Sonny 👋'), findsOneWidget);

      // Hanya ada satu tombol "+ Lapor Kendala" (tidak ada duplikat FAB di layar lebar)
      expect(find.text('+ Lapor Kendala'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);

      // Klik kartu kendala untuk membuka panel detail kanan
      await tester.tap(find.text('KDL-202610-0101'));
      await tester.pumpAndSettle();

      // Tombol kirim komentar terlihat dan dapat di-tap (hit-testable, tidak tertutupi FAB)
      final sendBtn = find.byIcon(Icons.send_rounded);
      expect(sendBtn, findsOneWidget);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('5. Layar Mobile (360x640): IssueDetailScreen tombol kirim komentar tidak tertutup FAB dan dapat di-tap', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: IssueDetailScreen(issueId: 101),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);
      final sendBtn = find.byIcon(Icons.send_rounded);
      expect(sendBtn, findsOneWidget);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });

  group('B. Narrow Screen & Large Text Overflow Audit (320dp, 360dp, textScaler 1.3)', () {
    testWidgets('1. Layar Sempit 320dp dengan textScaler 1.3: DashboardScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: DashboardScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('2. Layar Sempit 320dp dengan textScaler 1.3: IssuesListScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: IssuesListScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('3. Layar Sempit 320dp dengan textScaler 1.3: IssueDetailScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: IssueDetailScreen(issueId: 101),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('4. Layar Sempit 320dp dengan textScaler 1.3: ReportsScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: ReportsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('5. Layar Sempit 320dp dengan textScaler 1.3: SettingsScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: SettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('6. Layar Sempit 320dp dengan textScaler 1.3: ManageCategoriesScreen tidak overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: getTestOverrides(),
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(320, 600),
                textScaler: TextScaler.linear(1.3),
              ),
              child: ManageCategoriesScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
