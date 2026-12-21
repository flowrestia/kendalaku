import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/data/repositories/kendala_repository.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/issues/issue_wizard_screen.dart';
import 'package:mobile/views/settings/manage_users_screen.dart';
import 'package:mobile/views/settings/settings_screen.dart';
import 'package:mobile/views/widgets/filter_bottom_sheet.dart';
import 'package:mobile/views/widgets/reassign_modal.dart';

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

class _FakeUserRepo extends KendalaRepository {
  int? lastDeactivatedUserId;
  bool? lastDeactivatedValue;

  _FakeUserRepo() : super(apiClient: ApiClient());

  @override
  Future<User> setUserActive({required int id, required bool aktif}) async {
    lastDeactivatedUserId = id;
    lastDeactivatedValue = aktif;
    return User(
      id: id,
      nama: 'Rina Aktif',
      email: 'rina@kendalaku.com',
      role: 'petugas',
      aktif: aktif,
    );
  }
}

void main() {
  final adminUser = User(
    id: 1,
    nama: 'Sonny Admin',
    email: 'admin@kendalaku.com',
    role: 'admin',
    aktif: true,
  );

  final activePetugas = User(
    id: 2,
    nama: 'Rina Aktif',
    email: 'rina@kendalaku.com',
    role: 'petugas',
    aktif: true,
  );

  final inactivePetugas = User(
    id: 3,
    nama: 'Budi Nonaktif',
    email: 'budi@kendalaku.com',
    role: 'petugas',
    aktif: false,
  );

  final sampleIssue = OrderIssue(
    id: 101,
    orderId: 501,
    categoryId: 1,
    kodeKendala: 'KDL-202612-0101',
    judul: 'Kemasan sobek',
    deskripsi: 'Sobek di sudut.',
    status: 'baru',
    prioritas: 'tinggi',
    tenggatAt: DateTime.now().add(const Duration(hours: 6)).toIso8601String(),
    isOverdue: false,
    assignedTo: 2,
    isArchived: false,
    createdBy: 1,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    kodePesanan: 'ORD-202612-001',
    namaPelanggan: 'Toko Maju',
    produkPesanan: 'Kopi',
    categoryNama: 'Kemasan',
    categoryWarnaHex: '#10B981',
    categoryIkon: 'broken_image',
    assignedNama: 'Rina Aktif',
    createdByNama: 'Sonny Admin',
  );

  group('Batch 2 Widget Tests: Kelola Petugas & Active Dropdowns', () {
    testWidgets('SettingsScreen: Kelola Petugas hanya tampil untuk Admin', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(() => _MockAuthNotifier(adminUser))],
          child: MaterialApp(theme: AppTheme.lightTheme, home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_manage_users_tile')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authProvider.overrideWith(() => _MockAuthNotifier(activePetugas))],
          child: MaterialApp(theme: AppTheme.lightTheme, home: const SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_manage_users_tile')), findsNothing);
    });

    testWidgets('ManageUsersScreen: validasi form tambah, konfirmasi nonaktifkan, dan responsif 320dp Courtside Gelap', (tester) async {
      final fakeRepo = _FakeUserRepo();
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(adminUser)),
            repositoryProvider.overrideWithValue(fakeRepo),
            usersListProvider.overrideWith((ref) async => [adminUser, activePetugas, inactivePetugas]),
          ],
          child: MaterialApp(
            theme: AppTheme.courtsideDarkTheme,
            home: const MediaQuery(
              data: MediaQueryData(size: Size(320, 720), textScaler: TextScaler.linear(1.3)),
              child: ManageUsersScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rina Aktif'), findsOneWidget);
      expect(find.text('Budi Nonaktif'), findsOneWidget);
      expect(find.text('AKTIF'), findsWidgets);
      expect(find.text('NONAKTIF'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Buka form tambah dan uji validasi inline
      await tester.tap(find.byKey(const Key('add_user_fab')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('user_form_submit')));
      await tester.pumpAndSettle();

      expect(find.text('Nama minimal 2 karakter'), findsOneWidget);
      expect(find.text('Masukkan format email yang valid'), findsOneWidget);
      expect(find.text('Kata sandi minimal 8 karakter'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      // Konfirmasi nonaktifkan Rina Aktif
      await tester.tap(find.byKey(const Key('user_menu_2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nonaktifkan'));
      await tester.pumpAndSettle();

      expect(find.text('Nonaktifkan Pengguna?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm_toggle_active_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastDeactivatedUserId, 2);
      expect(fakeRepo.lastDeactivatedValue, isFalse);
    });

    testWidgets('Dropdown petugas di ReassignModal, FilterBottomSheet, dan IssueWizardScreen hanya menampilkan user aktif', (tester) async {
      final allUsers = [adminUser, activePetugas, inactivePetugas];

      // 1. ReassignModal
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(adminUser)),
            usersListProvider.overrideWith((ref) async => allUsers),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(body: ReassignModal(issue: sampleIssue, onSuccess: () {})),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      expect(find.textContaining('Rina Aktif'), findsWidgets);
      expect(find.textContaining('Budi Nonaktif'), findsNothing);

      // 2. FilterBottomSheet
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(adminUser)),
            categoriesProvider.overrideWith((ref) async => []),
            usersListProvider.overrideWith((ref) async => allUsers),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: FilterBottomSheet()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final filterDropdown = find.byKey(const Key('filter_assigned_dropdown'));
      await tester.ensureVisible(filterDropdown);
      await tester.tap(filterDropdown);
      await tester.pumpAndSettle();
      expect(find.text('Rina Aktif'), findsWidgets);
      expect(find.text('Budi Nonaktif'), findsNothing);

      // 3. IssueWizardScreen (langkah 3)
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _MockAuthNotifier(adminUser)),
            ordersProvider.overrideWith((ref) async => [
                  Order(id: 501, kodePesanan: 'ORD-1', namaPelanggan: 'Toko', produk: 'Kopi', jumlah: 1),
                ]),
            categoriesProvider.overrideWith((ref) async => [
                  ProblemCategory(id: 1, nama: 'Kemasan', warnaHex: '#10B981', ikon: 'broken_image', tenggatJam: 24, aktif: true),
                ]),
            usersListProvider.overrideWith((ref) async => allUsers),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const IssueWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      // Cek activeUsersListProvider langsung hanya berisi user aktif
      final container = ProviderScope.containerOf(tester.element(find.byType(IssueWizardScreen)));
      final activeUsers = container.read(activeUsersListProvider).asData?.value ?? [];
      expect(activeUsers.any((u) => u.id == 2), isTrue);
      expect(activeUsers.any((u) => u.id == 3), isFalse);
    });
  });
}
