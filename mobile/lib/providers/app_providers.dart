import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_mapper.dart';
import '../../core/utils/issue_draft_storage.dart';
import '../../data/models/models.dart';
import '../../data/repositories/kendala_repository.dart';

// ApiClient & Repository Provider
final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ApiClient.onUnauthorized = () {
    ref.read(authProvider.notifier).logout();
  };
  return client;
});

final repositoryProvider = Provider<KendalaRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return KendalaRepository(apiClient: client);
});

// Auth State
class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final User? user;
  final String? errorMessage;

  AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.user,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    User? user,
    String? errorMessage,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Run initial auth check
    checkInitialAuth();
    return AuthState();
  }

  Future<void> checkInitialAuth() async {
    final token = await ApiClient.getToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(isAuthenticated: false);
      return;
    }

    try {
      final repo = ref.read(repositoryProvider);
      final user = await repo.getMe();
      state = state.copyWith(
        isAuthenticated: true,
        user: user,
      );
    } catch (_) {
      await ApiClient.clearAuth();
      state = state.copyWith(isAuthenticated: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final repo = ref.read(repositoryProvider);
      final res = await repo.login(email, password);
      final user = res['user'] as User;
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: true,
        user: user,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: ErrorMapper.getMessage(e),
      );
      return false;
    }
  }

  Future<void> logout() async {
    final userId = state.user?.id;
    if (userId != null && userId > 0) {
      await IssueDraftStorage.clear(userId);
    }
    await ApiClient.clearAuth();
    state = AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

// Filter State untuk Issues List
class IssueFilterState {
  final String search;
  final String? status;
  final String? prioritas;
  final int? categoryId;
  final dynamic assignedTo; // int, String 'me', atau String 'unassigned'
  final String? assignedToLabel;
  final String? from;
  final String? to;
  final bool? isArchived;
  final bool? isOverdue;
  final String sortBy;
  final String order;

  IssueFilterState({
    this.search = '',
    this.status,
    this.prioritas,
    this.categoryId,
    this.assignedTo,
    this.assignedToLabel,
    this.from,
    this.to,
    this.isArchived,
    this.isOverdue,
    this.sortBy = 'created_at',
    this.order = 'desc',
  });

  IssueFilterState copyWith({
    String? search,
    String? status,
    String? prioritas,
    int? categoryId,
    dynamic assignedTo,
    String? assignedToLabel,
    String? from,
    String? to,
    bool? isArchived,
    bool? isOverdue,
    String? sortBy,
    String? order,
    bool clearStatus = false,
    bool clearPrioritas = false,
    bool clearCategory = false,
    bool clearAssigned = false,
    bool clearFrom = false,
    bool clearTo = false,
    bool clearArchived = false,
    bool clearOverdue = false,
    bool resetSort = false,
  }) {
    return IssueFilterState(
      search: search ?? this.search,
      status: clearStatus ? null : (status ?? this.status),
      prioritas: clearPrioritas ? null : (prioritas ?? this.prioritas),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      assignedTo: clearAssigned ? null : (assignedTo ?? this.assignedTo),
      assignedToLabel: clearAssigned ? null : (assignedToLabel ?? this.assignedToLabel),
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
      isArchived: clearArchived ? null : (isArchived ?? this.isArchived),
      isOverdue: clearOverdue ? null : (isOverdue ?? this.isOverdue),
      sortBy: resetSort ? 'created_at' : (sortBy ?? this.sortBy),
      order: resetSort ? 'desc' : (order ?? this.order),
    );
  }
}

class IssueFilterNotifier extends Notifier<IssueFilterState> {
  @override
  IssueFilterState build() => IssueFilterState();

  void updateFilter(IssueFilterState Function(IssueFilterState) update) {
    state = update(state);
    ref.read(issueLimitProvider.notifier).reset();
  }

  void reset() {
    state = IssueFilterState();
    ref.read(issueLimitProvider.notifier).reset();
  }
}

final issueFilterProvider = NotifierProvider<IssueFilterNotifier, IssueFilterState>(IssueFilterNotifier.new);

class IssueLimitNotifier extends Notifier<int> {
  static const int pageSize = 20;

  @override
  int build() => pageSize;

  void loadMore() => state = state + pageSize;
  void reset() => state = pageSize;
}

final issueLimitProvider = NotifierProvider<IssueLimitNotifier, int>(IssueLimitNotifier.new);

// Issues List Provider
final issuesListProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  final filter = ref.watch(issueFilterProvider);
  final limit = ref.watch(issueLimitProvider);

  return repo.getIssues(
    search: filter.search,
    status: filter.status,
    prioritas: filter.prioritas,
    categoryId: filter.categoryId,
    assignedTo: filter.assignedTo,
    from: filter.from,
    to: filter.to,
    isArchived: filter.isArchived,
    isOverdue: filter.isOverdue,
    sortBy: filter.sortBy,
    order: filter.order,
    page: 1,
    limit: limit,
  );
});

final overdueIssuesProvider = FutureProvider.autoDispose<List<OrderIssue>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  final res = await repo.getIssues(
    isOverdue: true,
    sortBy: 'tenggat_at',
    order: 'asc',
    page: 1,
    limit: 10,
  );
  return (res['items'] as List<OrderIssue>?) ?? const [];
});

/// Helper terpusat untuk meng-invalidate seluruh provider terkait setelah mutasi data kendala
void invalidateAfterIssueMutation(WidgetRef ref, [int? issueId]) {
  ref.invalidate(issuesListProvider);
  if (issueId != null && issueId > 0) {
    ref.invalidate(issueDetailProvider(issueId));
    ref.invalidate(issueTransitionsProvider(issueId));
    ref.invalidate(issueCommentsProvider(issueId));
    ref.invalidate(issueAttachmentsProvider(issueId));
  }
  ref.invalidate(dashboardSummaryProvider);
  ref.invalidate(dashboardCategoryStatsProvider);
  ref.invalidate(dashboardTrendProvider);
  ref.invalidate(dueSoonIssuesProvider);
  ref.invalidate(overdueIssuesProvider);
  ref.invalidate(reportRecapProvider);
  ref.invalidate(activitiesListProvider);
}

// Master Data Providers
final categoriesProvider = FutureProvider.autoDispose<List<ProblemCategory>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getCategories();
});

final ordersProvider = FutureProvider.autoDispose<List<Order>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getOrders();
});

final usersListProvider = FutureProvider.autoDispose<List<User>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getUsers();
});

final activeUsersListProvider = Provider.autoDispose<AsyncValue<List<User>>>((ref) {
  return ref.watch(usersListProvider).whenData(
        (list) => list.where((u) => u.aktif).toList(),
      );
});

// Single Issue Detail Provider
final issueDetailProvider = FutureProvider.autoDispose.family<OrderIssue, int>((ref, id) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getIssueDetail(id);
});

// Single Issue Transitions Provider
final issueTransitionsProvider = FutureProvider.autoDispose.family<List<IssueTransaction>, int>((ref, id) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getIssueTransitions(id);
});

// ---------------- PROVIDERS FASE 5: DASHBOARD & REPORT ----------------

final dashboardSummaryProvider = FutureProvider.autoDispose<DashboardSummary>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getDashboardSummary();
});

final dashboardCategoryStatsProvider = FutureProvider.autoDispose<List<CategoryStat>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getDashboardByCategory();
});

class DashboardTrendPeriodNotifier extends Notifier<String> {
  @override
  String build() => '7d';

  void setPeriod(String p) => state = p;
}

final dashboardTrendPeriodProvider = NotifierProvider.autoDispose<DashboardTrendPeriodNotifier, String>(
  DashboardTrendPeriodNotifier.new,
);

final dashboardTrendProvider = FutureProvider.autoDispose<List<TrendPoint>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  final period = ref.watch(dashboardTrendPeriodProvider);
  return repo.getDashboardTrend(period: period);
});

// Report Date Range State
class ReportDateRangeState {
  final DateTime? from;
  final DateTime? to;

  ReportDateRangeState({this.from, this.to});

  ReportDateRangeState copyWith({DateTime? from, DateTime? to, bool clear = false}) {
    if (clear) return ReportDateRangeState();
    return ReportDateRangeState(
      from: from ?? this.from,
      to: to ?? this.to,
    );
  }
}

class ReportDateRangeNotifier extends Notifier<ReportDateRangeState> {
  @override
  ReportDateRangeState build() => ReportDateRangeState();

  void setRange(DateTime? from, DateTime? to) => state = ReportDateRangeState(from: from, to: to);
  void clear() => state = ReportDateRangeState();
}

final reportDateRangeProvider = NotifierProvider.autoDispose<ReportDateRangeNotifier, ReportDateRangeState>(
  ReportDateRangeNotifier.new,
);

final reportRecapProvider = FutureProvider.autoDispose<ReportRecap>((ref) async {
  final repo = ref.watch(repositoryProvider);
  final range = ref.watch(reportDateRangeProvider);
  final fromStr = range.from != null ? '${range.from!.year}-${range.from!.month.toString().padLeft(2, '0')}-${range.from!.day.toString().padLeft(2, '0')}' : null;
  final toStr = range.to != null ? '${range.to!.year}-${range.to!.month.toString().padLeft(2, '0')}-${range.to!.day.toString().padLeft(2, '0')}' : null;
  return repo.getReportRecap(from: fromStr, to: toStr);
});

final activitiesListProvider = FutureProvider.autoDispose<List<ActivityLogItem>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getActivities();
});

// ---------------- PROVIDERS FASE 6: COMMENTS & DUE SOON ----------------

final issueCommentsProvider = FutureProvider.autoDispose.family<List<IssueComment>, int>((ref, issueId) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getComments(issueId);
});

final issueAttachmentsProvider = FutureProvider.autoDispose.family<List<IssueAttachment>, int>((ref, issueId) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getAttachments(issueId);
});

final dueSoonIssuesProvider = FutureProvider.autoDispose<List<OrderIssue>>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getIssuesDueSoon(hours: 24);
});

// ---------------- PROVIDERS FASE 7: THEME MODE ----------------

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String themePrefKey = 'kendalaku_theme_mode';

  @override
  ThemeMode build() {
    _loadTheme();
    return ThemeMode.system;
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(themePrefKey);
    if (saved == 'light') {
      state = ThemeMode.light;
    } else if (saved == 'dark') {
      state = ThemeMode.dark;
    } else if (saved == 'system') {
      state = ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    String val = 'system';
    if (mode == ThemeMode.light) val = 'light';
    if (mode == ThemeMode.dark) val = 'dark';
    await prefs.setString(themePrefKey, val);
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeStyleNotifier extends Notifier<AppThemeStyle> {
  static const String stylePrefKey = 'kendalaku_theme_style';

  @override
  AppThemeStyle build() {
    _loadStyle();
    return AppThemeStyle.indigo;
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(stylePrefKey);
    if (saved == 'courtside') {
      state = AppThemeStyle.courtside;
    } else if (saved == 'neuro') {
      state = AppThemeStyle.neuro;
    } else if (saved == 'indigo') {
      state = AppThemeStyle.indigo;
    }
  }

  Future<void> setThemeStyle(AppThemeStyle style) async {
    state = style;
    final prefs = await SharedPreferences.getInstance();
    final serialized = switch (style) {
      AppThemeStyle.courtside => 'courtside',
      AppThemeStyle.neuro => 'neuro',
      AppThemeStyle.indigo => 'indigo',
    };
    await prefs.setString(stylePrefKey, serialized);
  }
}

final themeStyleProvider = NotifierProvider<ThemeStyleNotifier, AppThemeStyle>(
  ThemeStyleNotifier.new,
);

// Integrasi API Jeejak (Admin)
final jeejakSettingsProvider = FutureProvider.autoDispose<JeejakSettings>((ref) async {
  final repo = ref.watch(repositoryProvider);
  return repo.getJeejakSettings();
});


