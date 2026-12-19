import 'package:flutter/material.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/rms_card.dart';
import '../../../auth/domain/entities/user_session.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../domain/entities/ai_analytics_models.dart';
import '../../domain/repositories/ai_analytics_repository.dart';
import '../widgets/ai_analytics_widgets.dart';

class AiAnalyticsScreen extends StatefulWidget {
  const AiAnalyticsScreen({
    super.key,
    this.repository,
    this.session,
  });

  final AiAnalyticsRepository? repository;
  final UserSession? session;

  @override
  State<AiAnalyticsScreen> createState() => _AiAnalyticsScreenState();
}

class _AiAnalyticsScreenState extends State<AiAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final AiAnalyticsRepository _repository;

  int _horizonDays = 7;
  String? _selectedIngredientId;

  // Per-tab futures
  late Future<SalesForecastResult> _salesFuture;
  late Future<IngredientDemandResult> _demandFuture;
  late Future<InventoryWasteResult> _wasteFuture;
  late Future<StaffingAnomalyResult> _anomalyFuture;
  late Future<ModelEvaluationResult> _evaluationFuture;

  UserSession? get _session =>
      widget.session ??
      (sl.isRegistered<AuthBloc>() ? sl<AuthBloc>().state.session : null);

  String? get _branchId {
    final s = _session;
    if (s == null) return null;
    if (s.role == StaffRole.ceo) return null;
    return s.branchId.isNotEmpty ? s.branchId : null;
  }

  bool get _canViewStaffingAnomalies {
    final role = _session?.role;
    return role == StaffRole.ceo || role == StaffRole.branchManager;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _repository = widget.repository ?? sl<AiAnalyticsRepository>();
    _loadAll();
  }

  void _loadAll() {
    _salesFuture = _repository.getSalesForecast(
      horizonDays: _horizonDays,
      branchId: _branchId,
    );
    _demandFuture = _repository.getIngredientDemand(
      horizonDays: _horizonDays,
      branchId: _branchId,
      ingredientId: _selectedIngredientId,
    );
    _wasteFuture = _repository.getInventoryWaste(
      horizonDays: _horizonDays,
      branchId: _branchId,
    );
    if (_canViewStaffingAnomalies) {
      _anomalyFuture = _repository.getStaffingAnomalies(
        branchId: _branchId,
      );
    } else {
      _anomalyFuture = Future.value(const StaffingAnomalyResult(items: []));
    }
    _evaluationFuture = _repository.getModelEvaluation();
  }

  void _onHorizonChanged(int days) {
    if (_horizonDays == days) return;
    setState(() {
      _horizonDays = days;
      _loadAll();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          'التحليلات الذكية',
          style: AppTypography.headlineSm.copyWith(fontSize: 18),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.onSurfaceVariant,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'توقعات المبيعات'),
            Tab(text: 'طلب الخامات'),
            Tab(text: 'توقعات الهدر'),
            Tab(text: 'مؤشرات الدوام'),
            Tab(text: 'تقييم النماذج'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSalesTab(),
          _buildDemandTab(),
          _buildWasteTab(),
          _buildAnomalyTab(),
          _buildEvaluationTab(),
        ],
      ),
    );
  }

  Widget _buildHorizonSelector() {
    return Row(
      children: [
        Text(
          'أفق التوقع:',
          style: AppTypography.bodyMd.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: AppSpacing.sm),
        for (final days in const [7, 14, 30]) ...[
          ChoiceChip(
            label: Text('$days يوم'),
            selected: _horizonDays == days,
            onSelected: (_) => _onHorizonChanged(days),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }

  Widget _buildSalesTab() {
    return FutureBuilder<SalesForecastResult>(
      future: _salesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _buildErrorView(
            snapshot.error!,
            onRetry: () => setState(() {
              _salesFuture = _repository.getSalesForecast(
                horizonDays: _horizonDays,
                branchId: _branchId,
              );
            }),
          );
        }
        final data = snapshot.data;
        if (data == null || data.points.isEmpty) {
          return AiStateMessageCard(
            icon: Icons.show_chart_rounded,
            title: 'لا توجد بيانات توقعات مبيعات',
            message: 'لم يُرجع الخادم نقاط توقعات لهذا النطاق الزمني.',
            onRetry: () => setState(() {
              _salesFuture = _repository.getSalesForecast(
                horizonDays: _horizonDays,
                branchId: _branchId,
              );
            }),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _salesFuture = _repository.getSalesForecast(
                horizonDays: _horizonDays,
                branchId: _branchId,
              );
            });
          },
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              ExperimentalDataBanner(
                isSampleData: data.isSampleData,
                dataSource: data.dataSource,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildHorizonSelector(),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: AiMetricTile(
                      label: 'إجمالي الإيرادات المتوقعة',
                      value: data.totalPredictedRevenue.toStringAsFixed(2),
                      subtitle: '${data.horizonDays} يوم',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: AiMetricTile(
                      label: 'المتوسط اليومي المتوقع',
                      value: data.averageDailyPredicted.toStringAsFixed(2),
                      accentColor: AppColors.tertiary,
                    ),
                  ),
                ],
              ),
              if (data.totalActualRevenue != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AiMetricTile(
                  label: 'إجمالي الإيرادات الفعلية (تاريخي)',
                  value: data.totalActualRevenue!.toStringAsFixed(2),
                  accentColor: AppColors.success,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              ForecastLineChart(points: data.points),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDemandTab() {
    return FutureBuilder<IngredientDemandResult>(
      future: _demandFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _buildErrorView(
            snapshot.error!,
            onRetry: () => setState(() {
              _demandFuture = _repository.getIngredientDemand(
                horizonDays: _horizonDays,
                branchId: _branchId,
                ingredientId: _selectedIngredientId,
              );
            }),
          );
        }
        final data = snapshot.data;
        if (data == null || data.items.isEmpty) {
          return AiStateMessageCard(
            icon: Icons.inventory_2_outlined,
            title: 'لا توجد بيانات طلب خامات',
            message: 'لا تتوفر توقعات طلب للخامات حالياً.',
            onRetry: () => setState(() {
              _demandFuture = _repository.getIngredientDemand(
                horizonDays: _horizonDays,
                branchId: _branchId,
                ingredientId: _selectedIngredientId,
              );
            }),
          );
        }

        final selectedItem = _selectedIngredientId == null
            ? data.items.first
            : data.items.firstWhere(
                (i) => i.ingredientId == _selectedIngredientId,
                orElse: () => data.items.first,
              );

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ExperimentalDataBanner(
              isSampleData: data.isSampleData,
              dataSource: data.dataSource,
            ),
            const SizedBox(height: AppSpacing.md),
            _buildHorizonSelector(),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: selectedItem.ingredientId,
              decoration: const InputDecoration(
                labelText: 'اختر الخامة',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final item in data.items)
                  DropdownMenuItem(
                    value: item.ingredientId,
                    child: Text('${item.ingredientName} (${item.unit})'),
                  ),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedIngredientId = val;
                });
              },
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AiMetricTile(
                    label: 'الكمية المتوقعة',
                    value:
                        '${selectedItem.predictedQuantity.toStringAsFixed(2)} ${selectedItem.unit}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AiMetricTile(
                    label: 'الكمية التاريخية',
                    value: selectedItem.historicalQuantity != null
                        ? '${selectedItem.historicalQuantity!.toStringAsFixed(2)} ${selectedItem.unit}'
                        : 'غير متوفر',
                    accentColor: AppColors.secondary,
                  ),
                ),
              ],
            ),
            if (selectedItem.series.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              ForecastLineChart(points: selectedItem.series),
            ],
          ],
        );
      },
    );
  }

  Widget _buildWasteTab() {
    return FutureBuilder<InventoryWasteResult>(
      future: _wasteFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _buildErrorView(
            snapshot.error!,
            onRetry: () => setState(() {
              _wasteFuture = _repository.getInventoryWaste(
                horizonDays: _horizonDays,
                branchId: _branchId,
              );
            }),
          );
        }
        final data = snapshot.data;
        if (data == null || data.items.isEmpty) {
          return AiStateMessageCard(
            icon: Icons.delete_outline_rounded,
            title: 'لا توجد بيانات توقعات هدر',
            message: 'لا تتوفر تحليلات هدر مخزون حالياً.',
            onRetry: () => setState(() {
              _wasteFuture = _repository.getInventoryWaste(
                horizonDays: _horizonDays,
                branchId: _branchId,
              );
            }),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ExperimentalDataBanner(
              isSampleData: data.isSampleData,
              dataSource: data.dataSource,
            ),
            const SizedBox(height: AppSpacing.md),
            AiMetricTile(
              label: 'إجمالي الهدر المتوقع (${data.horizonDays} يوم)',
              value: data.totalPredictedWaste.toStringAsFixed(2),
              accentColor: AppColors.warning,
            ),
            const SizedBox(height: AppSpacing.md),
            for (final item in data.items) ...[
              RmsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.ingredientName,
                            style: AppTypography.headlineSm.copyWith(fontSize: 16),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(
                              AppDimens.radiusFull,
                            ),
                          ),
                          child: Text(
                            '${item.predictedWasteQuantity.toStringAsFixed(2)} ${item.unit}',
                            style: AppTypography.bodyMd.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.explanation.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        item.explanation,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }

  Widget _buildAnomalyTab() {
    if (!_canViewStaffingAnomalies) {
      return const AiStateMessageCard(
        icon: Icons.lock_outline_rounded,
        title: 'صلاحية غير كافية',
        message:
            'عرض مؤشرات ساعات العمل متاح فقط لمديري الفروع والمدير التنفيذي.',
        iconColor: AppColors.error,
      );
    }

    return FutureBuilder<StaffingAnomalyResult>(
      future: _anomalyFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _buildErrorView(
            snapshot.error!,
            onRetry: () => setState(() {
              _anomalyFuture = _repository.getStaffingAnomalies(
                branchId: _branchId,
              );
            }),
          );
        }
        final data = snapshot.data;
        if (data == null || data.items.isEmpty) {
          return AiStateMessageCard(
            icon: Icons.schedule_rounded,
            title: 'لا توجد مؤشرات غير معتادة',
            message: 'لم يتم رصد فروقات إحصائية في ساعات العمل المسجلة.',
            onRetry: () => setState(() {
              _anomalyFuture = _repository.getStaffingAnomalies(
                branchId: _branchId,
              );
            }),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            ExperimentalDataBanner(
              isSampleData: data.isSampleData,
              dataSource: data.dataSource,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'ملاحظة: تعكس هذه المؤشرات تبايناً إحصائياً في ساعات العمل المسجلة للمراجعة الإدارية فقط، ولا تُعد إثبات مخالفة.',
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final item in data.items) ...[
              RmsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            item.employeeName,
                            style: AppTypography.headlineSm.copyWith(fontSize: 16),
                          ),
                        ),
                        Text(
                          item.date,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'المسجل: ${item.recordedHours.toStringAsFixed(1)} ساعة • المتوقع: ${item.expectedHours.toStringAsFixed(1)} ساعة',
                      style: AppTypography.bodyMd,
                    ),
                    if (item.reason.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'سبب المؤشر: ${item.reason}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }

  Widget _buildEvaluationTab() {
    return FutureBuilder<ModelEvaluationResult>(
      future: _evaluationFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _buildErrorView(
            snapshot.error!,
            onRetry: () => setState(() {
              _evaluationFuture = _repository.getModelEvaluation();
            }),
          );
        }
        final data = snapshot.data;
        if (data == null || data.models.isEmpty) {
          return AiStateMessageCard(
            icon: Icons.assessment_outlined,
            title: 'لا توجد بيانات تقييم نماذج',
            message: 'لم يتم استلام مقاييس تقييم النماذج من الخادم.',
            onRetry: () => setState(() {
              _evaluationFuture = _repository.getModelEvaluation();
            }),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const ExperimentalDataBanner(),
            const SizedBox(height: AppSpacing.md),
            for (final m in data.models) ...[
              RmsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            m.modelName,
                            style: AppTypography.headlineSm.copyWith(fontSize: 16),
                          ),
                        ),
                        Chip(
                          label: Text(
                            m.isExperimental ? 'تجريبي (${m.status})' : m.status,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (m.mae != null)
                          Text('MAE: ${m.mae!.toStringAsFixed(4)}'),
                        if (m.rmse != null)
                          Text('RMSE: ${m.rmse!.toStringAsFixed(4)}'),
                        if (m.r2 != null)
                          Text('R²: ${m.r2!.toStringAsFixed(4)}'),
                      ],
                    ),
                    if (m.datasetSource.isNotEmpty ||
                        m.lastUpdated.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'المصدر: ${m.datasetSource.isNotEmpty ? m.datasetSource : 'غير محدد'}'
                        '${m.lastUpdated.isNotEmpty ? ' • التحديث: ${m.lastUpdated}' : ''}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }

  Widget _buildErrorView(Object error, {required VoidCallback onRetry}) {
    if (error is AiEndpointUnavailableException) {
      return AiStateMessageCard(
        icon: Icons.cloud_off_rounded,
        title: 'الخدمة غير متاحة حالياً',
        message:
            'نقطة الاتصال (${error.endpoint}) غير مفعّلة بعد على الخادم الخلفي.',
        onRetry: onRetry,
        iconColor: AppColors.warning,
      );
    }
    return AiStateMessageCard(
      icon: Icons.error_outline_rounded,
      title: 'تعذر تحميل التحليلات',
      message: '$error',
      onRetry: onRetry,
      iconColor: AppColors.error,
    );
  }
}
