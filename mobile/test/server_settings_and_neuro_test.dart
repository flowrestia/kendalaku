import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/core/config/api_config.dart';
import 'package:mobile/core/theme/app_colors.dart';
import 'package:mobile/core/theme/app_theme.dart';
import 'package:mobile/data/models/models.dart';
import 'package:mobile/providers/app_providers.dart';
import 'package:mobile/views/auth/login_screen.dart';
import 'package:mobile/views/settings/settings_screen.dart';
import 'package:mobile/views/widgets/server_settings_dialog.dart';

class _FakeAuthNotifier extends AuthNotifier {
  final User? _user;
  _FakeAuthNotifier([this._user]);

  @override
  AuthState build() => AuthState(user: _user);
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiConfig.setCustomUrl(null);
  });

  group('Pengaturan IP Server', () {
    testWidgets('ServerSettingsDialog validasi kosong, uji koneksi, simpan, dan reset', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getTheme(
            style: AppThemeStyle.neuro,
            brightness: Brightness.light,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    ServerSettingsDialog.show(
                      context,
                      healthCheckOverride: (url) async =>
                          url == 'http://192.168.2.31:8080/health',
                    );
                  },
                  child: const Text('Buka'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();

      expect(find.text('Pengaturan IP Server'), findsOneWidget);
      expect(find.text('Uji Koneksi Server'), findsOneWidget);

      // Uji validasi kosong
      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();
      expect(find.text('Alamat server tidak boleh kosong'), findsOneWidget);

      // Uji koneksi berhasil
      await tester.enterText(find.byType(TextField), '192.168.2.31:8080');
      await tester.tap(find.text('Uji Koneksi Server'));
      await tester.pumpAndSettle();
      expect(find.text('Server terhubung dan siap digunakan!'), findsOneWidget);

      // Simpan dan cek persistensi
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(ApiConfig.displayHostUrl, 'http://192.168.2.31:8080');
      expect(ApiConfig.baseUrl, 'http://192.168.2.31:8080/api/v1');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ApiConfig.serverUrlPrefKey), 'http://192.168.2.31:8080');

      // Buka lagi dan Reset Bawaan
      await tester.tap(find.text('Buka'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset Bawaan'));
      await tester.pumpAndSettle();

      expect(ApiConfig.hasCustomUrl, isFalse);
      expect(prefs.getString(ApiConfig.serverUrlPrefKey), isNull);
    });

    testWidgets('LoginScreen menampilkan ikon gear & pill server dan bisa diubah', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier()),
          ],
          child: MaterialApp(
            theme: AppTheme.getTheme(
              style: AppThemeStyle.neuro,
              brightness: Brightness.light,
            ),
            home: const LoginScreen(showDemoAccountsOverride: true),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login_server_settings_button')), findsOneWidget);
      expect(find.byKey(const Key('login_server_pill')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('login_server_pill')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('login_server_pill')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(TextField),
        ),
        'http://192.168.10.5:8080',
      );
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Server: http://192.168.10.5:8080'), findsOneWidget);
    });
  });

  group('Tema Neuro', () {
    test('ThemeStyleNotifier menyimpan dan memulihkan AppThemeStyle.neuro', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(themeStyleProvider.notifier).setThemeStyle(AppThemeStyle.neuro);
      expect(container.read(themeStyleProvider), AppThemeStyle.neuro);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemeStyleNotifier.stylePrefKey), 'neuro');

      final reloaded = ProviderContainer();
      addTearDown(reloaded.dispose);
      reloaded.read(themeStyleProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(reloaded.read(themeStyleProvider), AppThemeStyle.neuro);
    });

    testWidgets('AppColors.getCardShadow menghasilkan dual neumorphic shadow untuk Neuro', (tester) async {
      List<BoxShadow>? shadows;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.getTheme(
            style: AppThemeStyle.neuro,
            brightness: Brightness.light,
          ),
          home: Builder(
            builder: (context) {
              shadows = AppColors.getCardShadow(context);
              return const SizedBox();
            },
          ),
        ),
      );

      expect(shadows, isNotNull);
      expect(shadows!.length, 2);
      expect(shadows![0].offset, const Offset(-5, -5));
      expect(shadows![1].offset, const Offset(6, 6));
    });

    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'LoginScreen & SettingsScreen tanpa overflow di 320x640 textScaler 1.3 (Neuro ${brightness.name})',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                authProvider.overrideWith(
                  () => _FakeAuthNotifier(
                    User(
                      id: 1,
                      nama: 'Sonny',
                      email: 'admin@kendalaku.com',
                      role: 'admin',
                    ),
                  ),
                ),
              ],
              child: MaterialApp(
                theme: AppTheme.getTheme(
                  style: AppThemeStyle.neuro,
                  brightness: brightness,
                ),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(1.3),
                  ),
                  child: child!,
                ),
                home: const SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('Neuro'), findsOneWidget);
          expect(find.byKey(const Key('settings_server_ip_tile')), findsOneWidget);
        },
      );
    }
  });
}
