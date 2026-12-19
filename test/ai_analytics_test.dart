import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rms_app/core/network/authenticated_api.dart';
import 'package:rms_app/features/ai_analytics/data/repositories/api_ai_analytics_repository.dart';
import 'package:rms_app/features/ai_analytics/domain/entities/ai_analytics_models.dart';
import 'package:rms_app/features/ai_analytics/domain/repositories/ai_analytics_repository.dart';
import 'package:rms_app/features/ai_analytics/presentation/screens/ai_analytics_screen.dart';
import 'package:rms_app/features/auth/domain/entities/user_session.dart';

class _FakeAiAnalyticsRepository implements AiAnalyticsRepository {
  _FakeAiAnalyticsRepository({
    this.salesFuture,
  });

  Future<SalesForecastResult>? salesFuture;

  @override
  Future<SalesForecastResult> getSalesForecast({
    int horizonDays = 7,
    String? branchId,
  }) =>
      salesFuture ??
      Future.value(
        const SalesForecastResult(
          horizonDays: 7,
          points: [
            ForecastPoint(date: '2026-12-01', actual: 100, predicted: 110),
            ForecastPoint(date: '2026-12-02', actual: 120, predicted: 115),
          ],
          totalPredictedRevenue: 225,
          averageDailyPredicted: 112.5,
          isSampleData: true,
          dataSource: 'Sushi Data Analytics (Sample)',
        ),
      );

  @override
  Future<IngredientDemandResult> getIngredientDemand({
    int horizonDays = 7,
    String? branchId,
    String? ingredientId,
  }) =>
      Future.value(
        const IngredientDemandResult(
          horizonDays: 7,
          items: [
            IngredientDemandItem(
              ingredientId: 'ing-1',
              ingredientName: 'أرز سوشي',
              unit: 'كجم',
              predictedQuantity: 15.5,
              historicalQuantity: 14.0,
            ),
          ],
        ),
      );

  @override
  Future<InventoryWasteResult> getInventoryWaste({
    int horizonDays = 7,
    String? branchId,
  }) =>
      Future.value(
        const InventoryWasteResult(
          horizonDays: 7,
          items: [
            InventoryWasteItem(
              ingredientId: 'ing-1',
              ingredientName: 'أرز سوشي',
              unit: 'كجم',
              predictedWasteQuantity: 1.2,
              explanation: 'تباين موسمي متوقع',
            ),
          ],
          totalPredictedWaste: 1.2,
        ),
      );

  @override
  Future<StaffingAnomalyResult> getStaffingAnomalies({String? branchId}) =>
      Future.value(
        const StaffingAnomalyResult(
          items: [
            StaffingAnomalyItem(
              employeeId: 'emp-1',
              employeeName: 'أحمد علي',
              date: '2026-12-01',
              recordedHours: 12.0,
              expectedHours: 8.0,
              anomalyScore: 0.85,
              reason: 'زيادة ساعات مسجلة مقارنة بالمتوسط',
            ),
          ],
        ),
      );

  @override
  Future<ModelEvaluationResult> getModelEvaluation() =>
      Future.value(
        const ModelEvaluationResult(
          models: [
            ModelEvaluationMetric(
              modelName: 'Sales',
              status: 'experimental',
              isExperimental: true,
              mae: 111.2705,
              rmse: 130.8040,
              r2: -0.5384,
              datasetSource: 'Sushi Data Analytics',
            ),
          ],
        ),
      );
}

Widget _wrapScreen(AiAnalyticsScreen screen) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: screen,
  );
}

void main() {
  group('AI Analytics Models', () {
    test('deserializes SalesForecastResult', () {
      final result = SalesForecastResult.fromJson({
        'horizon_days': 14,
        'total_predicted_revenue': 1500.5,
        'average_daily_predicted': 107.18,
        'is_sample_data': true,
        'data_source': 'Sushi Data Analytics',
        'points': [
          {'date': '2026-12-01', 'actual': 100, 'predicted': 105},
        ],
      });
      expect(result.horizonDays, 14);
      expect(result.points.length, 1);
      expect(result.points.first.actual, 100);
      expect(result.points.first.predicted, 105);
      expect(result.isSampleData, isTrue);
    });

    test('throws FormatException on invalid SalesForecastResult points', () {
      expect(
        () => SalesForecastResult.fromJson({'points': 'not-a-list'}),
        throwsFormatException,
      );
    });

    test('deserializes ModelEvaluationResult', () {
      final eval = ModelEvaluationResult.fromJson({
        'models': [
          {
            'model_name': 'Sales',
            'status': 'experimental',
            'is_experimental': true,
            'mae': 111.2705,
            'rmse': 130.8040,
            'r2': -0.5384,
          },
        ],
      });
      expect(eval.models.length, 1);
      expect(eval.models.first.mae, 111.2705);
      expect(eval.models.first.r2, -0.5384);
    });
  });

  group('AiAnalyticsScreen', () {
    const ceoSession = UserSession(
      id: 'u1',
      name: 'CEO',
      email: 'ceo@ras.test',
      role: StaffRole.ceo,
      token: 'tok',
    );

    const cashierSession = UserSession(
      id: 'u2',
      name: 'Cashier',
      email: 'cashier@ras.test',
      role: StaffRole.cashier,
      token: 'tok',
      branchId: 'b1',
    );

    testWidgets('shows loading indicator while waiting', (tester) async {
      final completer = Completer<SalesForecastResult>();
      final repo = _FakeAiAnalyticsRepository(salesFuture: completer.future);

      await tester.pumpWidget(
        _wrapScreen(AiAnalyticsScreen(repository: repo, session: ceoSession)),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('renders sales forecast and experimental banner', (tester) async {
      final repo = _FakeAiAnalyticsRepository();

      await tester.pumpWidget(
        _wrapScreen(AiAnalyticsScreen(repository: repo, session: ceoSession)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('نماذج تجريبية — بيانات عينة (Sample Data)'),
        findsOneWidget,
      );
      expect(find.text('225.00'), findsOneWidget);
    });

    testWidgets('renders unavailable state when endpoint returns 404/501',
        (tester) async {
      final repo = _FakeAiAnalyticsRepository(
        salesFuture: Future<SalesForecastResult>.delayed(
          Duration.zero,
          () => throw const AiEndpointUnavailableException(
            ApiAiAnalyticsRepository.salesForecastPath,
            'Not Found',
          ),
        ),
      );

      await tester.pumpWidget(
        _wrapScreen(AiAnalyticsScreen(repository: repo, session: ceoSession)),
      );
      await tester.pumpAndSettle();

      expect(find.text('الخدمة غير متاحة حالياً'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('renders error state on ApiException', (tester) async {
      final repo = _FakeAiAnalyticsRepository(
        salesFuture: Future<SalesForecastResult>.delayed(
          Duration.zero,
          () => throw const ApiException(500, 'Server Error'),
        ),
      );

      await tester.pumpWidget(
        _wrapScreen(AiAnalyticsScreen(repository: repo, session: ceoSession)),
      );
      await tester.pumpAndSettle();

      expect(find.text('تعذر تحميل التحليلات'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('renders empty state when points list is empty', (tester) async {
      final repo = _FakeAiAnalyticsRepository(
        salesFuture: Future.value(
          const SalesForecastResult(
            horizonDays: 7,
            points: [],
            totalPredictedRevenue: 0,
            averageDailyPredicted: 0,
          ),
        ),
      );

      await tester.pumpWidget(
        _wrapScreen(AiAnalyticsScreen(repository: repo, session: ceoSession)),
      );
      await tester.pumpAndSettle();

      expect(find.text('لا توجد بيانات توقعات مبيعات'), findsOneWidget);
    });

    testWidgets('denies staffing anomaly tab to cashier role', (tester) async {
      final repo = _FakeAiAnalyticsRepository();

      await tester.pumpWidget(
        _wrapScreen(
          AiAnalyticsScreen(repository: repo, session: cashierSession),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('مؤشرات الدوام'));
      await tester.pumpAndSettle();

      expect(find.text('صلاحية غير كافية'), findsOneWidget);
    });
  });
}
