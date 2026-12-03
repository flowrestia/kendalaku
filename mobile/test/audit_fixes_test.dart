import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/auth/login_screen.dart';
import 'package:mobile/views/error/error_screens.dart';
import 'package:mobile/views/reports/reports_screen.dart';
import 'package:mobile/views/widgets/issue_actions_helper.dart';
import 'package:mobile/views/widgets/issue_card.dart';
import 'package:mobile/views/widgets/reassign_modal.dart';

class _TestAuthNotifier extends AuthNotifier {
  final User? initialUser;
  _TestAuthNotifier([this.initialUser]);

  @override
  AuthState build() => AuthState(
        isAuthenticated: initialUser != null,
        user: initialUser,
      );

  @override
  Future<void> checkInitialAuth() async {}
}

void main() {
  final adminUser = User(id: 1, nama: 'Sonny Admin', email: 'admin@kendalaku.com', role: 'admin');
  final petugas1 = User(id: 2, nama: 'Rina Petugas', email: 'petugas1@kendalaku.com', role: 'petugas');
  final petugas2 = User(id: 3, nama: 'Budi Petugas', email: 'petugas2@kendalaku.com', role: 'petugas');

  OrderIssue makeIssue({String status = 'baru', int? assignedTo = 2}) {
    return OrderIssue(
      id: 101,
      orderId: 501,
      categoryId: 1,
      kodeKendala: 'KDL-202612-0101',
      judul: 'Paket rusak saat pengiriman',
      deskripsi: 'Kemasan penyok di sudut kanan.',
      status: status,
      prioritas: 'tinggi',
      tenggatAt: DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
      assignedTo: assignedTo,
      isArchived: false,
      createdBy: 1,
      createdAt: DateTime.now().toIso8601String(),
      updatedAt: DateTime.now().toIso8601String(),
      kodePesanan: 'ORD-2026-001',
      namaPelanggan: 'Andi',
      categoryNama: 'Kerusakan Barang',
      categoryWarnaHex: '#6C5CE7',
      categoryIkon: 'broken_image',
      assignedNama: 'Rina Petugas',
      createdByNama: 'Sonny Admin',
      isOverdue: false,
    );
  }

  group('LoginScreen Demo Flag Tests (A.1 & A.7)', () {
    testWidgets('Saat DEMO_MODE nonaktif: form kosong dan chip Akun Demo tersembunyi', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(null)),
          ],
          child: const MaterialApp(
            home: LoginScreen(showDemoAccountsOverride: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields[0].controller?.text, isEmpty);
      expect(textFields[1].controller?.text, isEmpty);
      expect(find.text('Akun Demo Cepat (Klik untuk Mengisi):'), findsNothing);
      expect(find.text('Admin (Sonny)'), findsNothing);
    });

    testWidgets('Saat DEMO_MODE aktif: chip Akun Demo tampil dan mengisi form saat diklik', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(null)),
          ],
          child: const MaterialApp(
            home: LoginScreen(showDemoAccountsOverride: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Akun Demo Cepat (Klik untuk Mengisi):'), findsOneWidget);
      await tester.ensureVisible(find.text('Admin (Sonny)'));
      await tester.tap(find.text('Admin (Sonny)'));
      await tester.pumpAndSettle();

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields[0].controller?.text, 'admin@kendalaku.com');
      expect(textFields[1].controller?.text, 'password123');
    });
  });

  group('ReassignModal Widget Tests (A.7)', () {
    testWidgets('Menampilkan daftar petugas (bukan admin) dan memvalidasi pilihan petugas', (tester) async {
      final issue = makeIssue();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(adminUser)),
            usersListProvider.overrideWith((ref) => [adminUser, petugas1, petugas2]),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ReassignModal(issue: issue, onSuccess: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pindahkan ke Petugas Lain'), findsOneWidget);
      // Admin tidak boleh muncul di pilihan petugas tujuan
      expect(find.text('Sonny Admin'), findsNothing);
      await tester.tap(find.text('Pilih petugas...'));
      await tester.pumpAndSettle();
      expect(find.text('Rina Petugas (Saat ini)'), findsWidgets);
      expect(find.text('Budi Petugas'), findsWidgets);

      // Tutup dropdown
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Submit tanpa memilih petugas -> muncul pesan validasi
      await tester.tap(find.text('Simpan & Alihkan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih petugas tujuan'), findsOneWidget);
    });
  });

  group('ReportsScreen Widget Tests (A.7)', () {
    testWidgets('Menampilkan metrik rekap, chip preset, dan tombol Ekspor CSV', (tester) async {
      final recap = ReportRecap(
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
            total: 28,
            status: StatusBreakdown(baru: 8, sedangDiproses: 10, menungguInformasi: 4, selesai: 5, ditolak: 1),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            reportRecapProvider.overrideWith((ref) => recap),
          ],
          child: const MaterialApp(
            home: ReportsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rekap & Laporan'), findsOneWidget);
      expect(find.text('Ekspor CSV'), findsOneWidget);
      expect(find.text('Semua'), findsOneWidget);
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('7 Hari'), findsOneWidget);
      expect(find.text('Bulan Ini'), findsOneWidget);
      expect(find.text('Kerusakan Barang'), findsWidgets);
    });
  });

  group('Error Screens Widget Tests (A.7)', () {
    testWidgets('NotFoundScreen, ForbiddenScreen, ServerErrorScreen menampilkan konten dan tombol Kembali ke Beranda', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: NotFoundScreen()));
      expect(find.text('KendalaKu'), findsOneWidget);
      expect(find.text('Halaman Tidak Ditemukan'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: ForbiddenScreen()));
      expect(find.text('Akses Ditolak'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: ServerErrorScreen()));
      expect(find.text('Gangguan Server'), findsOneWidget);
      expect(find.text('Kembali ke Beranda'), findsOneWidget);
    });
  });

  group('Role & Status Menu + Dialog Hapus Tests (A.5 & A.7)', () {
    testWidgets('Admin pada status baru melihat Edit, Arsipkan, dan Hapus permanen + dialog konfirmasi hapus', (tester) async {
      final issue = makeIssue(status: 'baru');
      bool deleteTriggered = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(adminUser)),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => IssueCard(
                  issue: issue,
                  canModify: true,
                  isAdmin: true,
                  onTap: () {},
                  onEdit: () {},
                  onArchive: () {},
                  onDelete: () {
                    deleteTriggered = true;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Edit kendala'), findsOneWidget);
      expect(find.text('Arsipkan'), findsOneWidget);
      expect(find.text('Hapus permanen'), findsOneWidget);

      await tester.tap(find.text('Hapus permanen'));
      await tester.pumpAndSettle();
      expect(deleteTriggered, isTrue);
    });

    testWidgets('Admin pada status selesai TIDAK melihat Hapus permanen atau Edit kendala, hanya Arsipkan', (tester) async {
      final issue = makeIssue(status: 'selesai');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueCard(
              issue: issue,
              canModify: true,
              isAdmin: true,
              onTap: () {},
              onEdit: () {},
              onArchive: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Hapus permanen'), findsNothing);
      expect(find.text('Edit kendala'), findsNothing);
      expect(find.text('Arsipkan'), findsOneWidget);
    });

    testWidgets('Petugas non-pemilik TIDAK melihat Ubah status, Edit, Arsipkan, atau Hapus permanen', (tester) async {
      final issue = makeIssue(status: 'baru', assignedTo: 3);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: IssueCard(
              issue: issue,
              canModify: false,
              isAdmin: false,
              onTap: () {},
              onEdit: () {},
              onArchive: () {},
              onDelete: () {},
            ),
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Ubah status'), findsNothing);
      expect(find.text('Edit kendala'), findsNothing);
      expect(find.text('Arsipkan'), findsNothing);
      expect(find.text('Hapus permanen'), findsNothing);
    });

    testWidgets('IssueActionDialogs.confirmDelete menampilkan dialog konfirmasi hapus permanen', (tester) async {
      final issue = makeIssue(status: 'baru');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  onPressed: () => IssueActionDialogs.confirmDelete(context, ref, issue),
                  child: const Text('Buka Dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('Hapus Permanen Kendala?'), findsOneWidget);
      expect(find.text('Hapus Permanen'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
    });
  });
}
