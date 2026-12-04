import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/app_providers.dart';

class MainShell extends ConsumerStatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _calculateSelectedIndex(BuildContext context) {
    try {
      final location = GoRouterState.of(context).matchedLocation;
      if (location.startsWith('/dashboard')) return 0;
      if (location.startsWith('/issues')) return 1;
      if (location.startsWith('/reports')) return 2;
      if (location.startsWith('/settings')) return 3;
      if (location.startsWith('/categories')) return 4;
    } catch (_) {}
    return 0;
  }

  void _onItemTapped(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/issues');
        break;
      case 2:
        context.go('/reports');
        break;
      case 3:
        context.go('/settings');
        break;
      case 4:
        context.go('/categories');
        break;
    }
  }

  String _getGreeting(String? name) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 11) {
      greeting = 'Selamat pagi';
    } else if (hour < 15) {
      greeting = 'Selamat siang';
    } else if (hour < 18) {
      greeting = 'Selamat sore';
    } else {
      greeting = 'Selamat malam';
    }
    final trimmed = name?.trim() ?? '';
    final firstName = trimmed.isNotEmpty ? trimmed.split(RegExp(r'\s+')).first : '';
    return firstName.isNotEmpty ? '$greeting, $firstName 👋' : '$greeting 👋';
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final selectedIndex = _calculateSelectedIndex(context);
    final authState = ref.watch(authProvider);
    final currentUser = authState.user;
    final isAdmin = currentUser?.role == 'admin';

    // Ambil jumlah kendala terlambat untuk badge lonceng
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final overdueCount = summaryAsync.when(
      data: (data) => data.terlambat,
      loading: () => 0,
      error: (_, _) => 0,
    );

    if (isWide) {
      final isDark = AppColors.isDark(context);

      return Scaffold(
        backgroundColor: AppColors.getBackgroundColor(context),
        body: Row(
          children: [
            // Sidebar Kiri (~240px) Learnova style
            Container(
              width: 240,
              decoration: BoxDecoration(
                color: AppColors.getCardColor(context),
                border: Border(
                  right: BorderSide(color: AppColors.getCardBorder(context), width: 1),
                ),
              ),
              child: Column(
                children: [
                  // Logo + Nama
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.assignment_late_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KendalaKu',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: AppColors.getTextMain(context),
                                  letterSpacing: -0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Order Issue Tracker',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.getTextMuted(context),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Divider(height: 1, color: AppColors.cardBorder),
                  const SizedBox(height: 16),

                  // Menu Navigasi
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      children: [
                        _buildSidebarItem(
                          context: context,
                          icon: Icons.dashboard_outlined,
                          selectedIcon: Icons.dashboard_rounded,
                          title: 'Beranda',
                          isSelected: selectedIndex == 0,
                          onTap: () => _onItemTapped(0, context),
                        ),
                        const SizedBox(height: 4),
                        _buildSidebarItem(
                          context: context,
                          icon: Icons.format_list_bulleted_rounded,
                          selectedIcon: Icons.format_list_bulleted_rounded,
                          title: 'Kendala',
                          isSelected: selectedIndex == 1,
                          onTap: () => _onItemTapped(1, context),
                        ),
                        const SizedBox(height: 4),
                        _buildSidebarItem(
                          context: context,
                          icon: Icons.bar_chart_outlined,
                          selectedIcon: Icons.bar_chart_rounded,
                          title: 'Laporan',
                          isSelected: selectedIndex == 2,
                          onTap: () => _onItemTapped(2, context),
                        ),
                        const SizedBox(height: 4),
                        _buildSidebarItem(
                          context: context,
                          icon: Icons.settings_outlined,
                          selectedIcon: Icons.settings_rounded,
                          title: 'Pengaturan',
                          isSelected: selectedIndex == 3,
                          onTap: () => _onItemTapped(3, context),
                        ),
                        if (isAdmin) ...[
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: Text(
                              'ADMINISTRASI',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                color: AppColors.getTextMuted(context),
                              ),
                            ),
                          ),
                          _buildSidebarItem(
                            context: context,
                            icon: Icons.category_outlined,
                            selectedIcon: Icons.category_rounded,
                            title: 'Kelola Kategori',
                            isSelected: selectedIndex == 4,
                            onTap: () => _onItemTapped(4, context),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Kartu Profil Ringkas di Dasar Sidebar
                  Container(
                    margin: const EdgeInsets.all(14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF13172B) : const Color(0xFFF3F4FC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.getCardBorder(context).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                          child: Text(
                            currentUser != null && currentUser.nama.isNotEmpty
                                ? currentUser.nama[0].toUpperCase()
                                : 'U',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                currentUser?.nama ?? 'Pengguna',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.getTextMain(context),
                                ),
                              ),
                              Text(
                                (currentUser?.role ?? 'Petugas').toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.isDark(context) ? AppColors.primaryLight : AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          tooltip: 'Keluar',
                          color: AppColors.getTextMuted(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          onPressed: () async {
                            await ref.read(authProvider.notifier).logout();
                            if (context.mounted) context.go('/login');
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Panel Kanan: Top Bar + Content
            Expanded(
              child: Column(
                children: [
                  // Top Bar
                  Container(
                    constraints: const BoxConstraints(minHeight: 70),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.getCardColor(context),
                      border: Border(
                        bottom: BorderSide(color: AppColors.getCardBorder(context), width: 1),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Salam Personal
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _getGreeting(currentUser?.nama),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.getTextMain(context),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                'Pantau dan selesaikan kendala pesanan hari ini',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.getTextMuted(context),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Search Box Global
                        Container(
                          width: 280,
                          height: 42,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(fontSize: 13, color: AppColors.getTextMain(context)),
                            decoration: InputDecoration(
                              hintText: 'Cari kendala, pesanan...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18, color: AppColors.getTextMuted(context)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                              fillColor: isDark ? const Color(0xFF13172B) : const Color(0xFFF3F4FC),
                              filled: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                              ),
                            ),
                            onSubmitted: (val) {
                              if (val.trim().isNotEmpty) {
                                ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(search: val.trim()));
                                context.go('/issues');
                              }
                            },
                          ),
                        ),

                        // Lonceng Notifikasi dengan Badge
                        IconButton(
                          tooltip: overdueCount > 0 ? '$overdueCount Kendala Terlambat' : 'Notifikasi',
                          onPressed: () {
                            if (overdueCount > 0) {
                              ref.read(issueFilterProvider.notifier).updateFilter((s) => s.copyWith(isOverdue: true));
                              context.go('/issues');
                            }
                          },
                          icon: Badge(
                            isLabelVisible: overdueCount > 0,
                            label: Text('$overdueCount', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                            backgroundColor: AppColors.statusRejected,
                            child: Icon(
                              Icons.notifications_outlined,
                              size: 22,
                              color: AppColors.getTextMain(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Tombol "+ Lapor Kendala"
                        FilledButton.icon(
                          onPressed: () => context.push('/issues/create'),
                          icon: const Icon(Icons.add_task_rounded, size: 18),
                          label: const Text('+ Lapor Kendala', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Konten Layar
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Mobile Layout (< 900px): Bottom Navigation 4 tab dengan padding aman
    return Scaffold(
      backgroundColor: AppColors.getBackgroundColor(context),
      body: widget.child,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.getCardColor(context),
          border: Border(top: BorderSide(color: AppColors.getCardBorder(context), width: 1)),
          boxShadow: AppColors.getCardShadow(context),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: selectedIndex > 3 ? 3 : selectedIndex,
            onTap: (idx) => _onItemTapped(idx, context),
            selectedItemColor: AppColors.primary,
            unselectedItemColor: AppColors.getTextMuted(context),
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
            showUnselectedLabels: true,
            elevation: 0,
            type: BottomNavigationBarType.fixed,
            backgroundColor: Colors.transparent,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard_rounded, color: AppColors.primary),
                label: 'Beranda',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.format_list_bulleted_rounded),
                activeIcon: Icon(Icons.format_list_bulleted_rounded, color: AppColors.primary),
                label: 'Kendala',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.bar_chart_outlined),
                activeIcon: Icon(Icons.bar_chart_rounded, color: AppColors.primary),
                label: 'Laporan',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.settings_outlined),
                activeIcon: Icon(Icons.settings_rounded, color: AppColors.primary),
                label: 'Pengaturan',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidebarItem({
    required BuildContext context,
    required IconData icon,
    required IconData selectedIcon,
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final activeBg = AppColors.primaryContainer;
    final activeFg = AppColors.primary;
    final inactiveFg = AppColors.getTextMuted(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? selectedIcon : icon,
                size: 20,
                color: isSelected ? activeFg : inactiveFg,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? activeFg : inactiveFg,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
