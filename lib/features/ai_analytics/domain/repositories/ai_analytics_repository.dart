import '../entities/ai_analytics_models.dart';

/// Thrown when an AI Analytics endpoint is not yet deployed or enabled
/// on the Go backend (e.g., HTTP 404 or 501).
class AiEndpointUnavailableException implements Exception {
  const AiEndpointUnavailableException(this.endpoint, [this.message = '']);

  final String endpoint;
  final String message;

  @override
  String toString() =>
      'AiEndpointUnavailableException($endpoint): $message';
}

abstract class AiAnalyticsRepository {
  Future<SalesForecastResult> getSalesForecast({
    int horizonDays = 7,
    String? branchId,
  });

  Future<IngredientDemandResult> getIngredientDemand({
    int horizonDays = 7,
    String? branchId,
    String? ingredientId,
  });

  Future<InventoryWasteResult> getInventoryWaste({
    int horizonDays = 7,
    String? branchId,
  });

  Future<StaffingAnomalyResult> getStaffingAnomalies({
    String? branchId,
  });

  Future<ModelEvaluationResult> getModelEvaluation();
}
