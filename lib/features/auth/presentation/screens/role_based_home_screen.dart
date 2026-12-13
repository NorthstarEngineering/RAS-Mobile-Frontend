import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/network/authenticated_api.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/user_session.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_state.dart';

class RoleBasedHomeScreen extends StatefulWidget {
  const RoleBasedHomeScreen({super.key});

  @override
  State<RoleBasedHomeScreen> createState() => _RoleBasedHomeScreenState();
}

class _RoleBasedHomeScreenState extends State<RoleBasedHomeScreen> {
  int _currentNavIndex = 0;
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  DateTime? _lastUpdated;

  _KpiResult _branchesKpi = const _KpiResult.loading();
  _KpiResult _employeesKpi = const _KpiResult.loading();
  _KpiResult _salesKpi = const _KpiResult.loading();
  _KpiResult _approvalsKpi = const _KpiResult.loading();

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  bool _canViewApprovals(UserSession? session) {
    final role = session?.role;
    return role == StaffRole.ceo ||
        role?.code.toUpperCase() == 'SUPPLY_MANAGER';
  }

  Future<void> _loadDashboard() async {
    if (!mounted) return;
    final session = context.read<AuthBloc>().state.session;
    final showApprovals = _canViewApprovals(session);

    setState(() {
      _isLoading = true;
      if (!_hasLoadedOnce) {
        _branchesKpi = const _KpiResult.loading();
        _employeesKpi = const _KpiResult.loading();
        _salesKpi = const _KpiResult.loading();
        _approvalsKpi = showApprovals
            ? const _KpiResult.loading()
            : const _KpiResult.restricted();
      }
    });

    if (!sl.isRegistered<AuthenticatedApi>()) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasLoadedOnce = true;
        const missingApi = _KpiResult.error('خدمة الاتصال بالخادم غير مفعلة');
        _branchesKpi = missingApi;
        _employeesKpi = missingApi;
        _salesKpi = missingApi;
        _approvalsKpi = showApprovals
            ? missingApi
            : const _KpiResult.restricted();
      });
      return;
    }

    final api = sl<AuthenticatedApi>();
    final results = await Future.wait<_KpiResult>([
      _safeFetch(() async => _parseBranches(await api.get('/api/v1/branches'))),
      _safeFetch(
        () async => _parseEmployees(await api.get('/api/v1/employees')),
      ),
      _safeFetch(
        () async => _parseSales(await api.get('/api/v1/reports/sales')),
      ),
      if (showApprovals)
        _safeFetch(
          () async =>
              _parseApprovals(await api.get('/api/v1/reports/approvals')),
        )
      else
        Future.value(const _KpiResult.restricted()),
    ]);

    if (!mounted) return;
    setState(() {
      _branchesKpi = results[0];
      _employeesKpi = results[1];
      _salesKpi = results[2];
      _approvalsKpi = results[3];
      _isLoading = false;
      _hasLoadedOnce = true;
      _lastUpdated = DateTime.now();
    });
  }

  Future<_KpiResult> _safeFetch(Future<_KpiResult> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.statusCode == 403) {
        return const _KpiResult.restricted();
      }
      if (e.statusCode == 404) {
        return const _KpiResult.unavailable();
      }
      return _KpiResult.error(e.message);
    } on TimeoutException {
      return const _KpiResult.error('انتهت مهلة الاتصال بالخادم');
    } on FormatException catch (e) {
      return _KpiResult.error(
        e.message.isNotEmpty ? e.message : 'استجابة غير صالحة من الخادم',
      );
    } catch (_) {
      return const _KpiResult.error('تعذر جلب البيانات من الخادم');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final userName =
            state.session?.name ?? state.session?.email ?? 'الحساب الحالي';
        final userRole = state.session?.role.titleArabic ?? 'الدور الحالي';
        final branchName = state.session?.branchName ?? 'الفرع المرتبط بالحساب';

        return Scaffold(
          backgroundColor: AppColors.surface,
          appBar: _buildAppBar(),
          body: SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadDashboard,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.margin,
                  vertical: AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Branch Selector & User Indicator Bar
                    _buildBranchContextBar(userName, userRole, branchName),
                    const SizedBox(height: AppSpacing.lg),

                    _buildDashboardSection(context, state.session),

                    const SizedBox(height: 80), // Padding for bottom nav
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surface.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 0,
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.brand,
              borderRadius: BorderRadius.all(Radius.circular(6)),
            ),
            alignment: Alignment.center,
            child: const Text(
              'R',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'RMS Ops',
            style: AppTypography.labelMd.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text('/', style: TextStyle(color: AppColors.secondary)),
          ),
          Text(
            'الرئيسية حسب الدور',
            style: AppTypography.headlineSm.copyWith(fontSize: 16),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: _isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                )
              : const Icon(Symbols.refresh, color: AppColors.primary),
          tooltip: 'تحديث المؤشرات',
          onPressed: _isLoading ? null : _loadDashboard,
        ),
        IconButton(
          icon: const Icon(Symbols.apps, color: AppColors.primary),
          tooltip: 'دليل شاشات النظام الـ 32',
          onPressed: () => _showAllScreensModal(context),
        ),
        IconButton(
          icon: const Icon(Symbols.notifications, color: AppColors.secondary),
          onPressed: () {},
        ),
        IconButton(
          tooltip: 'الملف الشخصي والحساب',
          onPressed: () => context.push('/profile'),
          icon: Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Symbols.person, size: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }

  Widget _buildBranchContextBar(String name, String role, String branchName) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(Symbols.store, size: 20, color: AppColors.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'فرع التشغيل:',
                        style: AppTypography.labelSm.copyWith(
                          fontSize: 10,
                          color: AppColors.secondary,
                        ),
                      ),
                      Text(
                        branchName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMd.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: const BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.all(Radius.circular(4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$name • $role',
                  style: AppTypography.labelSm.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppShadows.bottomNav,
      ),
      child: SafeArea(
        child: SizedBox(
          height: AppSizes.bottomNavHeight,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Symbols.dashboard, 'الرئيسية'),
              _buildNavItem(1, Symbols.storefront, 'الفروع'),
              _buildNavItem(2, Symbols.badge, 'الموظفون'),
              _buildNavItem(3, Symbols.inventory_2, 'العمليات'),
              _buildNavItem(4, Symbols.manage_accounts, 'الحساب'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _currentNavIndex == index;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDimens.radiusLg),
          onTap: () {
            setState(() => _currentNavIndex = index);
            if (index == 1) {
              context.push('/branches');
            } else if (index == 2) {
              context.push('/employees');
            } else if (index == 3) {
              context.push('/operations');
            } else if (index == 4) {
              context.push('/profile');
            }
          },
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? AppColors.primary : AppColors.secondary,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? AppColors.primary : AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAllScreensModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDimens.radiusXl),
            ),
          ),
          child: Column(
            children: [
              // Grab handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryFixed,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Symbols.grid_view,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'فهرس شاشات النظام (32 شاشة)',
                            style: AppTypography.headlineSm,
                          ),
                          Text(
                            'تنقل فوري لجميع شاشات الـ RMS ومراجعتها',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Symbols.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // Screens List
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  children: [
                    _buildScreenGroup(
                      title: 'القصة 1: المصادقة وإدارة الوصول (AUTH)',
                      count: '11 شاشة',
                      color: AppColors.primary,
                      items: [
                        _ScreenItem(
                          'AUTH-01: شاشة البداية (Splash)',
                          '/splash',
                          Symbols.bolt,
                        ),
                        _ScreenItem(
                          'AUTH-02: تسجيل الدخول (Login)',
                          '/login',
                          Symbols.login,
                        ),
                        _ScreenItem(
                          'AUTH-03: نسيت كلمة المرور',
                          '/auth/forgot-password',
                          Symbols.lock_reset,
                        ),
                        _ScreenItem(
                          'AUTH-04: التحقق برمز OTP',
                          '/auth/otp',
                          Symbols.password,
                        ),
                        _ScreenItem(
                          'AUTH-05: تعيين كلمة المرور الجديدة',
                          '/auth/reset-password',
                          Symbols.pin,
                        ),
                        _ScreenItem(
                          'AUTH-06: نجاح إعادة التعيين',
                          '/auth/success',
                          Symbols.check_circle,
                        ),
                        _ScreenItem(
                          'AUTH-07: تغيير كلمة المرور للمستخدم',
                          '/auth/change-password',
                          Symbols.key,
                        ),
                        _ScreenItem(
                          'AUTH-08: انتهاء مدة الجلسة',
                          '/auth/session-expired',
                          Symbols.lock_clock,
                        ),
                        _ScreenItem(
                          'AUTH-09: مسار غير مصرح به (403)',
                          '/auth/access-denied',
                          Symbols.gpp_bad,
                        ),
                        _ScreenItem(
                          'AUTH-10: الرئيسية الموجهة بالدور',
                          '/home',
                          Symbols.dashboard,
                        ),
                        _ScreenItem(
                          'AUTH-11: إدارة حسابات المدير التنفيذي',
                          '/auth/ceo/accounts',
                          Symbols.admin_panel_settings,
                        ),
                        _ScreenItem(
                          'PROFILE: الملف الشخصي وإدارة الأمان',
                          '/profile',
                          Symbols.manage_accounts,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'شبكة الفروع والمستودع المركزي (BRANCHES)',
                      count: '4 شاشات',
                      color: const Color(0xFFC2410C),
                      items: [
                        _ScreenItem(
                          'BR-01: قائمة شبكة الفروع',
                          '/branches',
                          Symbols.storefront,
                        ),
                        _ScreenItem(
                          'BR-02: إنشاء وتسجيل فرع جديد',
                          '/branches/create',
                          Symbols.add_business,
                        ),
                        _ScreenItem(
                          'BR-03: تفاصيل وتعديل بيانات الفرع',
                          '/branches/br_1',
                          Symbols.edit_location,
                        ),
                        _ScreenItem(
                          'BR-04: تفاصيل المستودع والمطبخ المركزي',
                          '/branches/central-kitchen',
                          Symbols.warehouse,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'القصة 3: إدارة شؤون الموظفين والرواتب (EMP)',
                      count: '6 شاشات',
                      color: const Color(0xFF006874),
                      items: [
                        _ScreenItem(
                          'EMP-01: قائمة الموظفين النشطين',
                          '/employees',
                          Symbols.group,
                        ),
                        _ScreenItem(
                          'EMP-02: بطاقة وتفاصيل الموظف',
                          '/employees/1',
                          Symbols.badge,
                        ),
                        _ScreenItem(
                          'EMP-03: تعديل بيانات الموظف',
                          '/employees/1/edit',
                          Symbols.edit,
                        ),
                        _ScreenItem(
                          'EMP-05: بيانات وهيكل الراتب والتعويض',
                          '/employees/1/compensation',
                          Symbols.payments,
                        ),
                        _ScreenItem(
                          'EMP-06: سجل الرواتب والدفعات التاريخية',
                          '/employees/1/pay-history',
                          Symbols.receipt_long,
                        ),
                        _ScreenItem(
                          'EMP-07: تعيين موظف جديد',
                          '/employees/create',
                          Symbols.person_add,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'القصة 4: الحضور والانصراف (ATT)',
                      count: '4 شاشات',
                      color: const Color(0xFF2E7D32),
                      items: [
                        _ScreenItem(
                          'ATT-01: كشف حضور طاقم الفرع',
                          '/attendance',
                          Symbols.how_to_reg,
                        ),
                        _ScreenItem(
                          'ATT-02: تفاصيل الحضور والتأخير',
                          '/attendance/details',
                          Symbols.schedule,
                        ),
                        _ScreenItem(
                          'ATT-03: تسوية وإعفاء خصم التأخير',
                          '/attendance/adjust',
                          Symbols.price_change,
                        ),
                        _ScreenItem(
                          'ATT-04: سجل الحضور التاريخي للموظف',
                          '/attendance/history',
                          Symbols.calendar_month,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'القصة 5: ساعات العمل الإضافي (OT)',
                      count: '4 شاشات',
                      color: const Color(0xFFE65100),
                      items: [
                        _ScreenItem(
                          'OT-01: سجل العمل الإضافي بالفرع',
                          '/overtime',
                          Symbols.more_time,
                        ),
                        _ScreenItem(
                          'OT-02: تسجيل ساعات إضافية جديدة',
                          '/overtime/create',
                          Symbols.add_alarm,
                        ),
                        _ScreenItem(
                          'OT-03: مراجعة ساعات العمل الإضافي',
                          '/overtime/review',
                          Symbols.fact_check,
                        ),
                        _ScreenItem(
                          'OT-04: اعتماد وقرار الساعات الإضافية',
                          '/overtime/review',
                          Symbols.approval,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'القصة 6: إدارة القائمة الموحدة (MENU)',
                      count: '6 شاشات',
                      color: const Color(0xFF6A1B9A),
                      items: [
                        _ScreenItem(
                          'MENU-01: القائمة الرئيسية الموحدة',
                          '/menu',
                          Symbols.restaurant_menu,
                        ),
                        _ScreenItem(
                          'MENU-02: فئات وتصنيفات القائمة',
                          '/menu/categories',
                          Symbols.category,
                        ),
                        _ScreenItem(
                          'MENU-03: تفاصيل الصنف والمكونات',
                          '/menu',
                          Symbols.lunch_dining,
                        ),
                        _ScreenItem(
                          'MENU-04: إنشاء / تعديل صنف',
                          '/menu/create',
                          Symbols.add_circle,
                        ),
                        _ScreenItem(
                          'MENU-05: طلبات تعديل الأصناف',
                          '/menu/requests',
                          Symbols.pending_actions,
                        ),
                        _ScreenItem(
                          'MENU-06: مراجعة طلب تعديل الصنف',
                          '/menu/requests',
                          Symbols.assignment,
                        ),
                      ],
                    ),
                    _buildScreenGroup(
                      title: 'القصة 7: تسعير الأصناف والاعتمادات (PRICE)',
                      count: '3 شاشات',
                      color: const Color(0xFF004D40),
                      items: [
                        _ScreenItem(
                          'PRICE-01: طلبات تغيير الأسعار',
                          '/pricing/requests',
                          Symbols.price_change,
                        ),
                        _ScreenItem(
                          'PRICE-02: مراجعة واعتماد طلب التسعير',
                          '/pricing/requests/pcr_1',
                          Symbols.approval,
                        ),
                        _ScreenItem(
                          'PRICE-03: سجل تغييرات الأسعار التاريخية',
                          '/pricing/history/item_1',
                          Symbols.history,
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScreenGroup({
    required String title,
    required String count,
    required Color color,
    required List<_ScreenItem> items,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppDimens.radiusLg),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          leading: Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          title: Text(
            title,
            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.bold),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count,
              style: AppTypography.labelSm.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              ),
            ),
          ),
          children: items.map((item) {
            return ListTile(
              dense: true,
              leading: Icon(item.icon, size: 20, color: color),
              title: Text(item.title, style: AppTypography.bodySm),
              subtitle: Text(
                item.route,
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.secondary,
                  fontSize: 10,
                ),
              ),
              trailing: const Icon(
                Symbols.chevron_left,
                size: 18,
                color: AppColors.secondary,
              ),
              onTap: () {
                Navigator.pop(context);
                context.push(item.route);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildDashboardSection(BuildContext context, UserSession? session) {
    final showApprovals = _canViewApprovals(session);
    final kpis = <_KpiCardData>[
      _KpiCardData(
        title: 'الفروع',
        icon: Symbols.storefront,
        accentColor: AppColors.primary,
        result: _branchesKpi,
        route: '/branches',
      ),
      _KpiCardData(
        title: 'الموظفون',
        icon: Symbols.group,
        accentColor: const Color(0xFF006874),
        result: _employeesKpi,
        route: '/employees',
      ),
      _KpiCardData(
        title: 'المبيعات',
        icon: Symbols.payments,
        accentColor: AppColors.success,
        result: _salesKpi,
        route: '/operations/sales',
      ),
      if (showApprovals)
        _KpiCardData(
          title: 'الموافقات المعلقة',
          icon: Symbols.pending_actions,
          accentColor: AppColors.warning,
          result: _approvalsKpi,
          route: '/operations/reports',
        ),
    ];

    final errorKpis = kpis
        .where((k) => k.result.status == _MetricStatus.error)
        .toList();
    final allErrored =
        _hasLoadedOnce && errorKpis.length == kpis.length && kpis.isNotEmpty;
    final hasPartialError =
        _hasLoadedOnce && errorKpis.isNotEmpty && !allErrored;
    final allEmpty =
        _hasLoadedOnce &&
        kpis.every((k) => k.result.status == _MetricStatus.empty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RmsSectionHeader(
          icon: Symbols.monitoring,
          title: 'مؤشرات لوحة التحكم',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_lastUpdated != null && !_isLoading)
                Text(
                  'آخر تحديث ${_formatTime(_lastUpdated!)}',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.secondary,
                    fontSize: 11,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              TextButton.icon(
                onPressed: _isLoading ? null : _loadDashboard,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Symbols.refresh, size: 16),
                label: Text(
                  _isLoading ? 'جاري التحديث...' : 'تحديث',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        if (_isLoading && !_hasLoadedOnce) ...[
          _buildLoadingCard(),
        ] else if (allErrored) ...[
          _buildErrorCard(errorKpis.first.result.message),
        ] else ...[
          if (hasPartialError) ...[
            RmsBanner(
              icon: Symbols.warning,
              tone: RmsBannerTone.error,
              message: 'تعذر تحديث بعض المؤشرات، اسحب للأسفل لإعادة المحاولة',
            ),
            const SizedBox(height: AppSpacing.md),
          ] else if (allEmpty) ...[
            const RmsBanner(
              icon: Symbols.info,
              tone: RmsBannerTone.notice,
              message: 'لا توجد بيانات مسجلة حالياً في المؤشرات المعروضة',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _buildKpiGrid(context, kpis),
        ],

        const SizedBox(height: AppSpacing.xl),
        const RmsSectionHeader(icon: Symbols.bolt, title: 'الوصول السريع'),
        const SizedBox(height: AppSpacing.md),
        _buildQuickNavigationGrid(context),
      ],
    );
  }

  Widget _buildLoadingCard() {
    return RmsCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'جاري تحميل مؤشرات الأداء المباشرة...',
            style: AppTypography.bodySm.copyWith(color: AppColors.secondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(String? message) {
    return RmsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RmsBanner(
            icon: Symbols.error,
            tone: RmsBannerTone.error,
            title: 'تعذر تحميل مؤشرات لوحة التحكم',
            message: message ?? 'تحقق من الاتصال بالخادم ثم أعد المحاولة.',
          ),
          const SizedBox(height: AppSpacing.md),
          RmsPrimaryButton(
            label: 'إعادة المحاولة',
            icon: Symbols.refresh,
            onPressed: _loadDashboard,
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(BuildContext context, List<_KpiCardData> kpis) {
    final rows = <Widget>[];
    for (var i = 0; i < kpis.length; i += 2) {
      final first = kpis[i];
      final second = i + 1 < kpis.length ? kpis[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildKpiCard(context, first)),
              if (second != null) ...[
                const SizedBox(width: AppSpacing.gutter),
                Expanded(child: _buildKpiCard(context, second)),
              ],
            ],
          ),
        ),
      );
      if (i + 2 < kpis.length) {
        rows.add(const SizedBox(height: AppSpacing.gutter));
      }
    }
    return Column(children: rows);
  }

  Widget _buildKpiCard(BuildContext context, _KpiCardData item) {
    final result = item.result;
    final String displayValue;
    final Color valueColor;
    final String subtitle;

    switch (result.status) {
      case _MetricStatus.loading:
        displayValue = '...';
        valueColor = AppColors.secondary;
        subtitle = 'جاري التحميل';
      case _MetricStatus.ready:
        displayValue = result.value;
        valueColor = AppColors.onSurface;
        subtitle = result.subtitle;
      case _MetricStatus.empty:
        displayValue = result.value;
        valueColor = AppColors.secondary;
        subtitle = result.subtitle;
      case _MetricStatus.restricted:
        displayValue = 'مقيد';
        valueColor = AppColors.secondary;
        subtitle = 'غير متاح لهذه الصلاحية';
      case _MetricStatus.unavailable:
        displayValue = 'غير متوفر';
        valueColor = AppColors.secondary;
        subtitle = 'لا تتوفر بيانات حالياً';
      case _MetricStatus.error:
        displayValue = '—';
        valueColor = AppColors.error;
        subtitle = result.message ?? 'تعذر التحميل';
    }

    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: AppRadius.xlAll,
      child: InkWell(
        onTap: () => context.push(item.route),
        borderRadius: AppRadius.xlAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.xlAll,
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.35),
            ),
            boxShadow: AppShadows.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: item.accentColor.withValues(alpha: 0.12),
                      borderRadius: AppRadius.lgAll,
                    ),
                    child: Icon(item.icon, size: 19, color: item.accentColor),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                displayValue,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headlineLg.copyWith(
                  fontSize:
                      result.status == _MetricStatus.ready ||
                          result.status == _MetricStatus.empty
                      ? 24
                      : 18,
                  color: valueColor,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSm.copyWith(
                  color: result.status == _MetricStatus.error
                      ? AppColors.error
                      : AppColors.secondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickNavigationGrid(BuildContext context) {
    const actions = [
      _QuickNavAction(
        title: 'الفروع',
        subtitle: 'إدارة الفروع والمستودع',
        route: '/branches',
        icon: Symbols.storefront,
        color: AppColors.primary,
      ),
      _QuickNavAction(
        title: 'الموظفون',
        subtitle: 'شؤون الموظفين والرواتب',
        route: '/employees',
        icon: Symbols.badge,
        color: Color(0xFF006874),
      ),
      _QuickNavAction(
        title: 'العمليات',
        subtitle: 'المبيعات والمخزون والتوريد',
        route: '/operations',
        icon: Symbols.inventory_2,
        color: AppColors.tertiary,
      ),
      _QuickNavAction(
        title: 'القائمة',
        subtitle: 'الأصناف والفئات والتسعير',
        route: '/menu',
        icon: Symbols.restaurant_menu,
        color: Color(0xFF6A1B9A),
      ),
    ];

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildQuickNavButton(context, actions[0])),
              const SizedBox(width: AppSpacing.gutter),
              Expanded(child: _buildQuickNavButton(context, actions[1])),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.gutter),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildQuickNavButton(context, actions[2])),
              const SizedBox(width: AppSpacing.gutter),
              Expanded(child: _buildQuickNavButton(context, actions[3])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickNavButton(BuildContext context, _QuickNavAction action) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: AppRadius.xlAll,
      child: InkWell(
        onTap: () => context.push(action.route),
        borderRadius: AppRadius.xlAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.xlAll,
            border: Border.all(
              color: AppColors.outlineVariant.withValues(alpha: 0.4),
            ),
            boxShadow: AppShadows.sm,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: action.color.withValues(alpha: 0.12),
                  borderRadius: AppRadius.lgAll,
                ),
                child: Icon(action.icon, size: 20, color: action.color),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      action.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(fontSize: 14),
                    ),
                    Text(
                      action.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.secondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Symbols.chevron_left,
                size: 18,
                color: AppColors.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  _KpiResult _parseBranches(dynamic data) {
    final list = _extractList(data, const [
      'branches',
      'data',
      'items',
      'results',
    ]);
    if (list != null) {
      final total = list.length;
      if (total == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا توجد فروع مسجلة',
        );
      }
      final active = list
          .whereType<Map>()
          .where((b) => b['is_active'] == true)
          .length;
      return _KpiResult.ready(
        value: '$total',
        subtitle: active > 0 ? '$active فرع نشط' : 'إجمالي الفروع المسجلة',
      );
    }

    final count = _extractInt(data, const ['total', 'count', 'branches_count']);
    if (count != null) {
      if (count == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا توجد فروع مسجلة',
        );
      }
      return _KpiResult.ready(
        value: '$count',
        subtitle: 'إجمالي الفروع المسجلة',
      );
    }

    return const _KpiResult.empty(value: '0', subtitle: 'لا توجد فروع مسجلة');
  }

  _KpiResult _parseEmployees(dynamic data) {
    final list = _extractList(data, const [
      'employees',
      'data',
      'items',
      'results',
    ]);
    if (list != null) {
      final total = list.length;
      if (total == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا يوجد موظفون مسجلون',
        );
      }
      final active = list.whereType<Map>().where((e) {
        return e['active'] == true ||
            e['is_active'] == true ||
            '${e['status']}'.toLowerCase() == 'active';
      }).length;
      return _KpiResult.ready(
        value: '$total',
        subtitle: active > 0 ? '$active موظف نشط' : 'إجمالي طاقم العمل',
      );
    }

    final count = _extractInt(data, const [
      'total',
      'count',
      'employees_count',
    ]);
    if (count != null) {
      if (count == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا يوجد موظفون مسجلون',
        );
      }
      return _KpiResult.ready(value: '$count', subtitle: 'إجمالي طاقم العمل');
    }

    return const _KpiResult.empty(
      value: '0',
      subtitle: 'لا يوجد موظفون مسجلون',
    );
  }

  _KpiResult _parseSales(dynamic data) {
    const amountKeys = [
      'total_sales',
      'totalSales',
      'net_sales',
      'netSales',
      'gross_sales',
      'grossSales',
      'total_revenue',
      'totalRevenue',
      'revenue',
      'total_amount',
      'totalAmount',
      'total',
      'amount',
    ];
    const orderKeys = [
      'total_orders',
      'totalOrders',
      'orders_count',
      'ordersCount',
      'transactions_count',
      'shifts_count',
      'count',
    ];

    dynamic target = data;
    if (data is Map) {
      if (data['summary'] is Map) {
        target = data['summary'];
      } else if (data['data'] is Map) {
        target = data['data'];
      }
    }

    if (target is Map) {
      final directAmount = _extractNum(target, amountKeys);
      final directOrders = _extractInt(target, orderKeys);
      final rows = _extractList(target, const [
        'sales',
        'data',
        'items',
        'rows',
        'branches',
        'daily',
        'results',
      ]);

      double? totalAmount = directAmount?.toDouble();
      int? ordersCount = directOrders;

      if (totalAmount == null && rows != null) {
        if (rows.isEmpty) {
          return const _KpiResult.empty(
            value: '0 ر.س',
            subtitle: 'لا توجد مبيعات مسجلة',
          );
        }
        double sum = 0;
        var hasAmount = false;
        var summedOrders = 0;
        var hasOrders = false;
        for (final row in rows.whereType<Map>()) {
          final rowAmount = _extractNum(row, amountKeys);
          if (rowAmount != null) {
            sum += rowAmount.toDouble();
            hasAmount = true;
          }
          final rowOrders = _extractInt(row, orderKeys);
          if (rowOrders != null) {
            summedOrders += rowOrders;
            hasOrders = true;
          }
        }
        if (hasAmount) {
          totalAmount = sum;
        }
        ordersCount ??= hasOrders ? summedOrders : rows.length;
      }

      if (totalAmount != null) {
        if (totalAmount == 0 && (ordersCount == null || ordersCount == 0)) {
          return const _KpiResult.empty(
            value: '0 ر.س',
            subtitle: 'لا توجد مبيعات مسجلة',
          );
        }
        return _KpiResult.ready(
          value: _formatCurrency(totalAmount),
          subtitle: ordersCount != null && ordersCount > 0
              ? '$ordersCount عملية مسجلة'
              : 'إجمالي المبيعات',
        );
      }

      if (ordersCount != null) {
        if (ordersCount == 0) {
          return const _KpiResult.empty(
            value: '0',
            subtitle: 'لا توجد مبيعات مسجلة',
          );
        }
        return _KpiResult.ready(
          value: '$ordersCount',
          subtitle: 'إجمالي العمليات',
        );
      }
    }

    if (target is List) {
      if (target.isEmpty) {
        return const _KpiResult.empty(
          value: '0 ر.س',
          subtitle: 'لا توجد مبيعات مسجلة',
        );
      }
      double sum = 0;
      var hasAmount = false;
      for (final row in target.whereType<Map>()) {
        final rowAmount = _extractNum(row, amountKeys);
        if (rowAmount != null) {
          sum += rowAmount.toDouble();
          hasAmount = true;
        }
      }
      if (hasAmount) {
        return _KpiResult.ready(
          value: _formatCurrency(sum),
          subtitle: '${target.length} سجل مبيعات',
        );
      }
      return _KpiResult.ready(
        value: '${target.length}',
        subtitle: 'سجلات المبيعات',
      );
    }

    return const _KpiResult.empty(
      value: '0 ر.س',
      subtitle: 'لا توجد مبيعات مسجلة',
    );
  }

  _KpiResult _parseApprovals(dynamic data) {
    final list = _extractList(data, const [
      'approvals',
      'pending',
      'items',
      'requests',
      'data',
      'rows',
      'results',
    ]);
    if (list != null) {
      final count = list.length;
      if (count == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا توجد موافقات معلقة',
        );
      }
      return _KpiResult.ready(
        value: '$count',
        subtitle: 'بانتظار المراجعة والاعتماد',
      );
    }

    final directCount = _extractInt(data, const [
      'pending_count',
      'pendingCount',
      'total_pending',
      'totalPending',
      'total',
      'count',
    ]);
    if (directCount != null) {
      if (directCount == 0) {
        return const _KpiResult.empty(
          value: '0',
          subtitle: 'لا توجد موافقات معلقة',
        );
      }
      return _KpiResult.ready(
        value: '$directCount',
        subtitle: 'بانتظار المراجعة والاعتماد',
      );
    }

    if (data is Map) {
      var groupedCount = 0;
      var foundGroup = false;
      for (final value in data.values) {
        if (value is List) {
          groupedCount += value.length;
          foundGroup = true;
        } else if (value is num) {
          groupedCount += value.toInt();
          foundGroup = true;
        }
      }
      if (foundGroup) {
        if (groupedCount == 0) {
          return const _KpiResult.empty(
            value: '0',
            subtitle: 'لا توجد موافقات معلقة',
          );
        }
        return _KpiResult.ready(
          value: '$groupedCount',
          subtitle: 'بانتظار المراجعة والاعتماد',
        );
      }
    }

    return const _KpiResult.empty(
      value: '0',
      subtitle: 'لا توجد موافقات معلقة',
    );
  }

  List<dynamic>? _extractList(dynamic data, List<String> keys) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in keys) {
        final value = data[key];
        if (value is List) return value;
      }
      final nested = data['data'];
      if (nested is Map) {
        for (final key in keys) {
          final value = nested[key];
          if (value is List) return value;
        }
      }
    }
    return null;
  }

  num? _extractNum(Map data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value;
      if (value is String) {
        final parsed = num.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  int? _extractInt(dynamic data, List<String> keys) {
    if (data is! Map) return null;
    return _extractNum(data, keys)?.toInt();
  }

  String _formatCurrency(double amount) {
    final formatted = amount % 1 == 0
        ? amount.toStringAsFixed(0)
        : amount.toStringAsFixed(2);
    return '$formatted ر.س';
  }

  String _formatTime(DateTime time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}

enum _MetricStatus { loading, ready, empty, restricted, unavailable, error }

class _KpiResult {
  const _KpiResult._({
    required this.status,
    this.value = '',
    this.subtitle = '',
    this.message,
  });

  const _KpiResult.loading() : this._(status: _MetricStatus.loading);

  const _KpiResult.ready({required String value, required String subtitle})
    : this._(status: _MetricStatus.ready, value: value, subtitle: subtitle);

  const _KpiResult.empty({required String value, required String subtitle})
    : this._(status: _MetricStatus.empty, value: value, subtitle: subtitle);

  const _KpiResult.restricted() : this._(status: _MetricStatus.restricted);

  const _KpiResult.unavailable() : this._(status: _MetricStatus.unavailable);

  const _KpiResult.error(String message)
    : this._(status: _MetricStatus.error, message: message);

  final _MetricStatus status;
  final String value;
  final String subtitle;
  final String? message;
}

class _KpiCardData {
  const _KpiCardData({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.result,
    required this.route,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final _KpiResult result;
  final String route;
}

class _QuickNavAction {
  const _QuickNavAction({
    required this.title,
    required this.subtitle,
    required this.route,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final String route;
  final IconData icon;
  final Color color;
}

class _ScreenItem {
  final String title;
  final String route;
  final IconData icon;

  const _ScreenItem(this.title, this.route, this.icon);
}
