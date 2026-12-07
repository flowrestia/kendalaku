import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/categories/manage_categories_screen.dart';
import 'package:mobile/views/dashboard/dashboard_screen.dart';
import 'package:mobile/views/error/error_screens.dart';
import 'package:mobile/views/issues/issue_detail_screen.dart';
import 'package:mobile/views/issues/issue_wizard_screen.dart';
import 'package:mobile/views/issues/issues_list_screen.dart';
import 'package:mobile/views/reports/reports_screen.dart';
import 'package:mobile/views/settings/settings_screen.dart';
import 'package:mobile/views/shell/main_shell.dart';
import 'package:mobile/views/widgets/design_system.dart';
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

void main() {
  final testUser = User(
    id: 1,
    nama: 'Sonny Pratama',
    email: 'sonny@kendalaku.com',
    role: 'admin',
  );

  final sampleIssue = OrderIssue(
    id: 101,
    orderId: 501,
    categoryId: 1,
    kodeKendala: 'KDL-202610-0101',
    judul: 'Kemasan sobek dan sebagian isi basah di perjalanan',
    deskripsi: 'Barang diterima dalam kondisi kemasan luar sobek.',
    status: 'baru',
    prioritas: 'tinggi',
    tenggatAt: DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
    isOverdue: false,
    assignedTo: 1,
    isArchived: false,
    createdBy: 1,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    kodePesanan: 'ORD-202610-001',
    namaPelanggan: 'PT Maju Bersama',
    produkPesanan: 'Kardus Box Ukuran Besar',
    categoryNama: 'Kerusakan Barang',
    categoryWarnaHex: '#6C5CE7',
    categoryIkon: 'broken_image',
    assignedNama: 'Sonny Pratama',
    createdByNama: 'Sonny Pratama',
  );

  final sampleSummary = DashboardSummary(
    total: 42,
    terlambat: 3,
    jatuhTempoSegera: 2,
    baru: 8,
    sedangDiproses: 15,
    menungguInformasi: 4,
    selesai: 12,
    ditolak: 0,
    rataRataWaktuJam: 4.5,
    persentaseSelesai: 28.6,
  );

  List<dynamic> buildOverrides() {
    return [
      authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
      dashboardSummaryProvider.overrideWith((ref) async => sampleSummary),
      dashboardCategoryStatsProvider.overrideWith((ref) async => [
            CategoryStat(
              categoryId: 1,
              nama: 'Kerusakan Barang',
              warnaHex: '#6C5CE7',
              ikon: 'broken_image',
              total: 20,
              persentase: 47.6,
            ),
          ]),
      dashboardTrendProvider.overrideWith((ref) async => [
            TrendPoint(label: 'Sen', tanggal: '2026-12-01', totalMasuk: 4, totalSelesai: 2),
            TrendPoint(label: 'Sel', tanggal: '2026-12-02', totalMasuk: 6, totalSelesai: 5),
          ]),
      dueSoonIssuesProvider.overrideWith((ref) async => [sampleIssue]),
      issuesListProvider.overrideWith((ref) async => {
            'data': [sampleIssue],
            'total': 1,
          }),
    ];
  }

  Widget wrapWithCourtside({
    required Widget child,
    required Brightness brightness,
    required Size size,
    double textScale = 1.0,
  }) {
    return ProviderScope(
      overrides: buildOverrides().cast(),
      child: MaterialApp(
        theme: AppTheme.courtsideLightTheme,
        darkTheme: AppTheme.courtsideDarkTheme,
        themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child,
        ),
      ),
    );
  }

  group('Courtside Theme Visual & Responsive Tests', () {
    test('Palet Courtside terang & gelap sesuai spesifikasi', () {
      final light = AppBrandTheme.courtside(isDark: false);
      expect(light.primary, const Color(0xFF0E6B3F));
      expect(light.secondary, const Color(0xFF5E9A6E));
      expect(light.accentPink, const Color(0xFFF287B7));
      expect(light.lightPink, const Color(0xFFFBB6D5));
      expect(light.background, const Color(0xFFF6F4EE));
      expect(light.surface, Colors.white);
      expect(light.textMain, const Color(0xFF12301F));
      expect(light.cardRadius, inInclusiveRange(20.0, 24.0));
      expect(light.usePillButtons, isTrue);
      expect(light.useScallopedShapes, isTrue);
      expect(light.useScriptHeadings, isTrue);

      final dark = AppBrandTheme.courtside(isDark: true);
      expect(dark.background, const Color(0xFF0F1F17));
      expect(dark.surface, const Color(0xFF16291F));
      expect(dark.primary, const Color(0xFF4FB07A));
    });

    testWidgets('DashboardScreen Courtside Terang (320dp, textScaler 1.3) tanpa overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapWithCourtside(
        child: const DashboardScreen(),
        brightness: Brightness.light,
        size: const Size(320, 720),
        textScale: 1.3,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(GradientHeroCard), findsOneWidget);
      expect(find.byType(CourtsideHeaderStripes), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('DashboardScreen Courtside Gelap (360dp, textScaler 1.3) tanpa overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapWithCourtside(
        child: const DashboardScreen(),
        brightness: Brightness.dark,
        size: const Size(360, 780),
        textScale: 1.3,
      ));
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF0F1F17));
      expect(tester.takeException(), isNull);
    });

    testWidgets('MainShell & DashboardScreen Courtside Terang (1280x800) tanpa overflow', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapWithCourtside(
        child: const MainShell(child: DashboardScreen()),
        brightness: Brightness.light,
        size: const Size(1280, 800),
      ));
      await tester.pumpAndSettle();

      expect(find.text('KendalaKu'), findsOneWidget);
      expect(find.byType(CourtsideHeaderStripes), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('IssuesListScreen & NotFoundScreen Courtside Terang & Gelap tanpa overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapWithCourtside(
        child: const IssuesListScreen(),
        brightness: Brightness.light,
        size: const Size(320, 720),
        textScale: 1.3,
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(wrapWithCourtside(
        child: const NotFoundScreen(),
        brightness: Brightness.dark,
        size: const Size(320, 720),
        textScale: 1.3,
      ));
      await tester.pumpAndSettle();
      expect(find.byType(CourtsideBotanicalIllustration), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SettingsScreen: ganti Gaya Warna ke Courtside tersimpan di SharedPreferences & dimuat ulang', (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: buildOverrides().cast(),
          child: Consumer(
            builder: (context, ref, _) {
              final style = ref.watch(themeStyleProvider);
              final mode = ref.watch(themeModeProvider);
              return MaterialApp(
                theme: AppTheme.getTheme(style: style, brightness: Brightness.light),
                darkTheme: AppTheme.getTheme(style: style, brightness: Brightness.dark),
                themeMode: mode,
                home: const SettingsScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final styleSegFinder = find.byKey(const Key('theme_style_segmented_button'));
      await tester.scrollUntilVisible(styleSegFinder, 200);
      await tester.tap(find.text('Courtside'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeStyleNotifier.stylePrefKey), 'courtside');

      // Verifikasi dimuat ulang pada ProviderContainer baru
      container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(themeStyleProvider), AppThemeStyle.indigo);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      expect(container.read(themeStyleProvider), AppThemeStyle.courtside);
    });
  });

  group('Courtside No-Indigo Audit Tests Across All Screens', () {
    const indigoColors = <int>{
      0xFF6C5CE7,
      0xFF8E78FF,
      0xFF5B4DDB,
      0xFF4F46E5,
      0xFFEEECFB,
    };

    void assertNoIndigoOnPrimaryAccents(WidgetTester tester) {
      for (final fab in tester.widgetList<FloatingActionButton>(find.byType(FloatingActionButton))) {
        if (fab.backgroundColor != null) {
          expect(indigoColors.contains(fab.backgroundColor!.toARGB32()), isFalse,
              reason: 'FAB backgroundColor masih memakai warna indigo');
        }
      }
      for (final pie in tester.widgetList<PieChart>(find.byType(PieChart))) {
        for (final s in pie.data.sections) {
          expect(indigoColors.contains(s.color.toARGB32()), isFalse,
              reason: 'PieChartSectionData masih memakai warna indigo');
        }
      }
      for (final line in tester.widgetList<LineChart>(find.byType(LineChart))) {
        for (final b in line.data.lineBarsData) {
          if (b.color != null) {
            expect(indigoColors.contains(b.color!.toARGB32()), isFalse,
                reason: 'LineChartBarData masih memakai warna indigo');
          }
        }
      }
      for (final btn in tester.widgetList<FilledButton>(find.byType(FilledButton))) {
        final bg = btn.style?.backgroundColor?.resolve({});
        if (bg != null) {
          expect(indigoColors.contains(bg.toARGB32()), isFalse,
              reason: 'FilledButton backgroundColor masih memakai warna indigo');
        }
      }
      for (final icon in tester.widgetList<Icon>(find.byType(Icon))) {
        if (icon.color != null) {
          expect(indigoColors.contains(icon.color!.toARGB32()), isFalse,
              reason: 'Icon (${icon.icon}) masih memakai warna indigo');
        }
      }
    }

    final emeraldIssue = OrderIssue(
      id: 201,
      orderId: 501,
      categoryId: 1,
      kodeKendala: 'KDL-202612-0201',
      judul: 'Paket tertahan di gudang transit',
      deskripsi: 'Perlu tindak lanjut kurir lokal.',
      status: 'sedang_diproses',
      prioritas: 'tinggi',
      tenggatAt: DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
      isOverdue: false,
      assignedTo: 1,
      isArchived: false,
      createdBy: 1,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
      kodePesanan: 'ORD-202612-010',
      namaPelanggan: 'Toko Sinar Jaya',
      produkPesanan: 'Kopi Arabika 1kg',
      categoryNama: 'Keterlambatan Kurir',
      categoryWarnaHex: '#10B981',
      categoryIkon: 'local_shipping',
      assignedNama: 'Sonny Pratama',
      createdByNama: 'Sonny Pratama',
    );

    final emeraldCategory = ProblemCategory(
      id: 1,
      nama: 'Keterlambatan Kurir',
      warnaHex: '#10B981',
      ikon: 'local_shipping',
      tenggatJam: 24,
      aktif: true,
    );

    final sampleRecap = ReportRecap(
      totalKendala: 12,
      kategoriPalingSering: 'Keterlambatan Kurir',
      rekapStatus: StatusBreakdown(
        baru: 2,
        sedangDiproses: 4,
        menungguInformasi: 1,
        selesai: 5,
        ditolak: 0,
      ),
      perKategori: [
        CategoryRecapItem(
          categoryId: 1,
          nama: 'Keterlambatan Kurir',
          warnaHex: '#10B981',
          total: 12,
          status: StatusBreakdown(
            baru: 2,
            sedangDiproses: 4,
            menungguInformasi: 1,
            selesai: 5,
            ditolak: 0,
          ),
        ),
      ],
    );

    List<dynamic> fullOverrides() {
      return [
        authProvider.overrideWith(() => _MockAuthNotifier(testUser)),
        dashboardSummaryProvider.overrideWith((ref) async => sampleSummary),
        dashboardCategoryStatsProvider.overrideWith((ref) async => [
              CategoryStat(
                categoryId: 1,
                nama: 'Keterlambatan Kurir',
                warnaHex: '#10B981',
                ikon: 'local_shipping',
                total: 20,
                persentase: 47.6,
              ),
            ]),
        dashboardTrendProvider.overrideWith((ref) async => [
              TrendPoint(label: 'Sen', tanggal: '2026-12-01', totalMasuk: 4, totalSelesai: 2),
              TrendPoint(label: 'Sel', tanggal: '2026-12-02', totalMasuk: 6, totalSelesai: 5),
            ]),
        dueSoonIssuesProvider.overrideWith((ref) async => [emeraldIssue]),
        issuesListProvider.overrideWith((ref) async => {
              'data': [emeraldIssue],
              'total': 1,
            }),
        issueDetailProvider(201).overrideWith((ref) async => emeraldIssue),
        issueTransitionsProvider(201).overrideWith((ref) async => [
              IssueTransaction(
                id: 1,
                issueId: 201,
                statusSebelumnya: 'baru',
                statusBaru: 'sedang_diproses',
                catatanTindakan: 'Sedang dicek ke pihak ekspedisi',
                olehUserId: 1,
                namaUser: 'Sonny Pratama',
                createdAt: DateTime.now().toIso8601String(),
              ),
            ]),
        issueCommentsProvider(201).overrideWith((ref) async => [
              IssueComment(
                id: 1,
                issueId: 201,
                userId: 1,
                userNama: 'Sonny Pratama',
                tipe: 'komentar',
                isi: 'Sudah dihubungi kurirnya.',
                createdAt: DateTime.now().toIso8601String(),
              ),
              IssueComment(
                id: 2,
                issueId: 201,
                userId: 1,
                userNama: 'Sistem',
                tipe: 'sistem',
                isi: 'Status diubah ke Sedang Diproses',
                createdAt: DateTime.now().toIso8601String(),
              ),
            ]),
        categoriesProvider.overrideWith((ref) async => [emeraldCategory]),
        ordersProvider.overrideWith((ref) async => [
              Order(
                id: 501,
                kodePesanan: 'ORD-202612-010',
                namaPelanggan: 'Toko Sinar Jaya',
                produk: 'Kopi Arabika 1kg',
                jumlah: 2,
              ),
            ]),
        reportRecapProvider.overrideWith((ref) async => sampleRecap),
      ];
    }

    Widget wrapFullCourtside({
      required Widget child,
      Brightness brightness = Brightness.light,
      Size size = const Size(412, 915),
    }) {
      return ProviderScope(
        overrides: fullOverrides().cast(),
        child: MaterialApp(
          theme: AppTheme.courtsideLightTheme,
          darkTheme: AppTheme.courtsideDarkTheme,
          themeMode: brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
          home: MediaQuery(
            data: MediaQueryData(size: size),
            child: child,
          ),
        ),
      );
    }

    testWidgets('DashboardScreen, IssuesListScreen, IssueDetailScreen Courtside tanpa warna indigo', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapFullCourtside(
        child: const DashboardScreen(),
        size: const Size(1280, 800),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);

      await tester.pumpWidget(wrapFullCourtside(
        child: const IssuesListScreen(),
        size: const Size(412, 915),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);

      await tester.pumpWidget(wrapFullCourtside(
        child: const IssueDetailScreen(issueId: 201),
        size: const Size(412, 915),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);
    });

    testWidgets('ReportsScreen, ManageCategoriesScreen, IssueWizardScreen Courtside tanpa warna indigo', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(wrapFullCourtside(
        child: const ReportsScreen(),
        size: const Size(412, 915),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);

      await tester.pumpWidget(wrapFullCourtside(
        child: const ManageCategoriesScreen(),
        size: const Size(412, 915),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);

      await tester.pumpWidget(wrapFullCourtside(
        child: const IssueWizardScreen(),
        size: const Size(412, 915),
      ));
      await tester.pumpAndSettle();
      assertNoIndigoOnPrimaryAccents(tester);
    });
  });
}
