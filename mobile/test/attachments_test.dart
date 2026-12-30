import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/issues/issue_detail_screen.dart';

void main() {
  final sampleUser = User(
    id: 1,
    nama: 'Sonny Admin',
    email: 'admin@kendalaku.com',
    role: 'admin',
  );

  final sampleIssue = OrderIssue(
    id: 77,
    kodeKendala: 'KDL-202612-0077',
    orderId: 1,
    categoryId: 1,
    judul: 'Kemasan penyok saat diterima kurir',
    deskripsi: 'Sudut kardus penyok dan perlu bukti foto.',
    prioritas: 'tinggi',
    status: 'sedang_diproses',
    tenggatAt: '2026-12-23T10:00:00Z',
    assignedTo: 2,
    isArchived: false,
    createdBy: 1,
    createdAt: '2026-12-22T04:00:00Z',
    updatedAt: '2026-12-22T04:00:00Z',
    kodePesanan: 'ORD-2026-0001',
    namaPelanggan: 'Andi Pratama',
    categoryNama: 'Kerusakan Barang',
    categoryWarnaHex: '#EF4444',
    categoryIkon: 'broken_image_rounded',
    assignedNama: 'Rina Petugas',
    createdByNama: 'Sonny Admin',
    isOverdue: false,
  );

  group('Lampiran Kendala (issue_attachments)', () {
    testWidgets('Menampilkan daftar lampiran & bebas overflow pada 320dp textScaler 1.3', (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final attachments = [
        IssueAttachment(
          id: 10,
          issueId: 77,
          namaFile: 'foto_kerusakan_kardus_sangat_panjang_sekali.png',
          path: 'uploads/issues/77/10_foto.png',
          createdAt: '2026-12-22T05:00:00Z',
        ),
        IssueAttachment(
          id: 11,
          issueId: 77,
          namaFile: 'berita_acara.pdf',
          path: 'uploads/issues/77/11_ba.pdf',
          createdAt: '2026-12-22T05:05:00Z',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier(sampleUser)),
            issueDetailProvider(77).overrideWith((ref) async => sampleIssue),
            issueTransitionsProvider(77).overrideWith((ref) async => const []),
            issueCommentsProvider(77).overrideWith((ref) async => const []),
            issueAttachmentsProvider(77).overrideWith((ref) async => attachments),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
              child: child!,
            ),
            home: const IssueDetailScreen(issueId: 77),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lampiran'), findsOneWidget);
      expect(find.text('Lampirkan'), findsOneWidget);
      expect(find.text('foto_kerusakan_kardus_sangat_panjang_sekali.png'), findsOneWidget);
      expect(find.text('berita_acara.pdf'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Menampilkan empty state saat belum ada lampiran', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier(sampleUser)),
            issueDetailProvider(77).overrideWith((ref) async => sampleIssue),
            issueTransitionsProvider(77).overrideWith((ref) async => const []),
            issueCommentsProvider(77).overrideWith((ref) async => const []),
            issueAttachmentsProvider(77).overrideWith((ref) async => const []),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const IssueDetailScreen(issueId: 77),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada lampiran foto.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeAuthNotifier extends AuthNotifier {
  final User _user;
  _FakeAuthNotifier(this._user);

  @override
  AuthState build() => AuthState(isAuthenticated: true, user: _user);
}
