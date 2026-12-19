import '../../../../core/network/authenticated_api.dart';
import '../../domain/entities/ai_analytics_models.dart';
import '../../domain/repositories/ai_analytics_repository.dart';

/// Live repository for AI Analytics endpoints proxied through the
/// authenticated Go backend API.
///
/// Never calls the internal Python FastAPI inference service or S3 directly.
class ApiAiAnalyticsRepository implements AiAnalyticsRepository {
  ApiAiAnalyticsRepository(this._api);

  final AuthenticatedApi _api;

  static const String salesForecastPath = '/api/v1/ai/sales-forecast';
  static const String ingredientDemandPath = '/api/v1/ai/ingredient-demand';
  static const String inventoryWastePath = '/api/v1/ai/inventory-waste';
  static const String staffingAnomaliesPath = '/api/v1/ai/staffing-anomalies';
  static const String modelEvaluationPath = '/api/v1/ai/model-evaluation';

  @override
  Future<SalesForecastResult> getSalesForecast({
    int horizonDays = 7,
    String? branchId,
  }) async {
    final query = _buildQuery({
      'horizon_days': '$horizonDays',
      if (branchId != null && branchId.isNotEmpty) 'branch_id': branchId,
    });
    final map = await _getMap('$salesForecastPath$query');
    return SalesForecastResult.fromJson(map);
  }

  @override
  Future<IngredientDemandResult> getIngredientDemand({
    int horizonDays = 7,
    String? branchId,
    String? ingredientId,
  }) async {
    final query = _buildQuery({
      'horizon_days': '$horizonDays',
      if (branchId != null && branchId.isNotEmpty) 'branch_id': branchId,
      if (ingredientId != null && ingredientId.isNotEmpty)
        'ingredient_id': ingredientId,
    });
    final map = await _getMap('$ingredientDemandPath$query');
    return IngredientDemandResult.fromJson(map);
  }

  @override
  Future<InventoryWasteResult> getInventoryWaste({
    int horizonDays = 7,
    String? branchId,
  }) async {
    final query = _buildQuery({
      'horizon_days': '$horizonDays',
      if (branchId != null && branchId.isNotEmpty) 'branch_id': branchId,
    });
    final map = await _getMap('$inventoryWastePath$query');
    return InventoryWasteResult.fromJson(map);
  }

  @override
  Future<StaffingAnomalyResult> getStaffingAnomalies({
    String? branchId,
  }) async {
    final query = _buildQuery({
      if (branchId != null && branchId.isNotEmpty) 'branch_id': branchId,
    });
    final map = await _getMap('$staffingAnomaliesPath$query');
    return StaffingAnomalyResult.fromJson(map);
  }

  @override
  Future<ModelEvaluationResult> getModelEvaluation() async {
    final map = await _getMap(modelEvaluationPath);
    return ModelEvaluationResult.fromJson(map);
  }

  Future<Map<String, dynamic>> _getMap(String path) async {
    try {
      final raw = await _api.get(path);
      if (raw is Map<String, dynamic>) {
        final inner = raw['data'];
        if (inner is Map<String, dynamic>) {
          return inner;
        }
        return raw;
      }
      throw const FormatException('Invalid AI analytics response payload');
    } on ApiException catch (e) {
      if (e.statusCode == 404 || e.statusCode == 501 || e.statusCode == 503) {
        throw AiEndpointUnavailableException(path, e.message);
      }
      rethrow;
    }
  }

  String _buildQuery(Map<String, String> params) {
    if (params.isEmpty) return '';
    return '?${Uri(queryParameters: params).query}';
  }
}
