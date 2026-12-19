import 'package:equatable/equatable.dart';

/// Represents a single data point in a time-series forecast or historical series.
class ForecastPoint extends Equatable {
  const ForecastPoint({
    required this.date,
    this.actual,
    this.predicted,
    this.lowerBound,
    this.upperBound,
  });

  final String date;
  final double? actual;
  final double? predicted;
  final double? lowerBound;
  final double? upperBound;

  factory ForecastPoint.fromJson(Map<String, dynamic> json) {
    return ForecastPoint(
      date: '${json['date'] ?? json['timestamp'] ?? ''}',
      actual: _toDoubleOrNull(json['actual'] ?? json['actual_value']),
      predicted: _toDoubleOrNull(json['predicted'] ?? json['predicted_value']),
      lowerBound: _toDoubleOrNull(json['lower_bound']),
      upperBound: _toDoubleOrNull(json['upper_bound']),
    );
  }

  @override
  List<Object?> get props => [date, actual, predicted, lowerBound, upperBound];
}

/// Sales forecasting response from the authenticated Go backend.
class SalesForecastResult extends Equatable {
  const SalesForecastResult({
    required this.horizonDays,
    required this.points,
    required this.totalPredictedRevenue,
    required this.averageDailyPredicted,
    this.totalActualRevenue,
    this.isSampleData = true,
    this.dataSource = '',
    this.branchId = '',
  });

  final int horizonDays;
  final List<ForecastPoint> points;
  final double totalPredictedRevenue;
  final double averageDailyPredicted;
  final double? totalActualRevenue;
  final bool isSampleData;
  final String dataSource;
  final String branchId;

  factory SalesForecastResult.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] ?? json['forecast'] ?? const <dynamic>[];
    if (rawPoints is! List) {
      throw const FormatException('Invalid sales forecast points payload');
    }
    return SalesForecastResult(
      horizonDays: _toInt(json['horizon_days'], fallback: 7),
      points: rawPoints
          .whereType<Map<String, dynamic>>()
          .map(ForecastPoint.fromJson)
          .toList(),
      totalPredictedRevenue:
          _toDoubleOrNull(json['total_predicted_revenue']) ?? 0.0,
      averageDailyPredicted:
          _toDoubleOrNull(json['average_daily_predicted']) ?? 0.0,
      totalActualRevenue: _toDoubleOrNull(json['total_actual_revenue']),
      isSampleData: json['is_sample_data'] as bool? ?? true,
      dataSource: '${json['data_source'] ?? ''}',
      branchId: '${json['branch_id'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [
        horizonDays,
        points,
        totalPredictedRevenue,
        averageDailyPredicted,
        totalActualRevenue,
        isSampleData,
        dataSource,
        branchId,
      ];
}

/// Ingredient-level demand forecast item.
class IngredientDemandItem extends Equatable {
  const IngredientDemandItem({
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.predictedQuantity,
    this.historicalQuantity,
    this.series = const [],
  });

  final String ingredientId;
  final String ingredientName;
  final String unit;
  final double predictedQuantity;
  final double? historicalQuantity;
  final List<ForecastPoint> series;

  factory IngredientDemandItem.fromJson(Map<String, dynamic> json) {
    final rawSeries = json['series'] ?? json['points'] ?? const <dynamic>[];
    return IngredientDemandItem(
      ingredientId: '${json['ingredient_id'] ?? json['id'] ?? ''}',
      ingredientName: '${json['ingredient_name'] ?? json['name'] ?? ''}',
      unit: '${json['unit'] ?? ''}',
      predictedQuantity:
          _toDoubleOrNull(json['predicted_quantity'] ?? json['predicted']) ??
              0.0,
      historicalQuantity: _toDoubleOrNull(
        json['historical_quantity'] ?? json['actual'],
      ),
      series: rawSeries is List
          ? rawSeries
              .whereType<Map<String, dynamic>>()
              .map(ForecastPoint.fromJson)
              .toList()
          : const [],
    );
  }

  @override
  List<Object?> get props => [
        ingredientId,
        ingredientName,
        unit,
        predictedQuantity,
        historicalQuantity,
        series,
      ];
}

class IngredientDemandResult extends Equatable {
  const IngredientDemandResult({
    required this.horizonDays,
    required this.items,
    this.isSampleData = true,
    this.dataSource = '',
    this.branchId = '',
  });

  final int horizonDays;
  final List<IngredientDemandItem> items;
  final bool isSampleData;
  final String dataSource;
  final String branchId;

  factory IngredientDemandResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['ingredients'] ?? const <dynamic>[];
    if (rawItems is! List) {
      throw const FormatException('Invalid ingredient demand items payload');
    }
    return IngredientDemandResult(
      horizonDays: _toInt(json['horizon_days'], fallback: 7),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(IngredientDemandItem.fromJson)
          .toList(),
      isSampleData: json['is_sample_data'] as bool? ?? true,
      dataSource: '${json['data_source'] ?? ''}',
      branchId: '${json['branch_id'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [horizonDays, items, isSampleData, dataSource, branchId];
}

/// Inventory waste forecast item.
class InventoryWasteItem extends Equatable {
  const InventoryWasteItem({
    required this.ingredientId,
    required this.ingredientName,
    required this.unit,
    required this.predictedWasteQuantity,
    this.riskLevel = 'medium',
    this.explanation = '',
  });

  final String ingredientId;
  final String ingredientName;
  final String unit;
  final double predictedWasteQuantity;
  final String riskLevel;
  final String explanation;

  factory InventoryWasteItem.fromJson(Map<String, dynamic> json) {
    return InventoryWasteItem(
      ingredientId: '${json['ingredient_id'] ?? json['id'] ?? ''}',
      ingredientName: '${json['ingredient_name'] ?? json['name'] ?? ''}',
      unit: '${json['unit'] ?? ''}',
      predictedWasteQuantity: _toDoubleOrNull(
            json['predicted_waste_quantity'] ?? json['predicted_waste'],
          ) ??
          0.0,
      riskLevel: '${json['risk_level'] ?? 'medium'}',
      explanation: '${json['explanation'] ?? json['note'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [
        ingredientId,
        ingredientName,
        unit,
        predictedWasteQuantity,
        riskLevel,
        explanation,
      ];
}

class InventoryWasteResult extends Equatable {
  const InventoryWasteResult({
    required this.horizonDays,
    required this.items,
    required this.totalPredictedWaste,
    this.isSampleData = true,
    this.dataSource = '',
    this.branchId = '',
  });

  final int horizonDays;
  final List<InventoryWasteItem> items;
  final double totalPredictedWaste;
  final bool isSampleData;
  final String dataSource;
  final String branchId;

  factory InventoryWasteResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['waste_items'] ?? const <dynamic>[];
    if (rawItems is! List) {
      throw const FormatException('Invalid inventory waste items payload');
    }
    return InventoryWasteResult(
      horizonDays: _toInt(json['horizon_days'], fallback: 7),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(InventoryWasteItem.fromJson)
          .toList(),
      totalPredictedWaste:
          _toDoubleOrNull(json['total_predicted_waste']) ?? 0.0,
      isSampleData: json['is_sample_data'] as bool? ?? true,
      dataSource: '${json['data_source'] ?? ''}',
      branchId: '${json['branch_id'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [
        horizonDays,
        items,
        totalPredictedWaste,
        isSampleData,
        dataSource,
        branchId,
      ];
}

/// Staffing working-hours anomaly record.
/// Note: Anomalies indicate statistical deviation in recorded hours,
/// never misconduct or proof of wrongdoing.
class StaffingAnomalyItem extends Equatable {
  const StaffingAnomalyItem({
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.recordedHours,
    required this.expectedHours,
    required this.anomalyScore,
    required this.reason,
    this.branchName = '',
  });

  final String employeeId;
  final String employeeName;
  final String date;
  final double recordedHours;
  final double expectedHours;
  final double anomalyScore;
  final String reason;
  final String branchName;

  factory StaffingAnomalyItem.fromJson(Map<String, dynamic> json) {
    return StaffingAnomalyItem(
      employeeId: '${json['employee_id'] ?? ''}',
      employeeName: '${json['employee_name'] ?? ''}',
      date: '${json['date'] ?? json['shift_date'] ?? ''}',
      recordedHours: _toDoubleOrNull(json['recorded_hours']) ?? 0.0,
      expectedHours: _toDoubleOrNull(json['expected_hours']) ?? 0.0,
      anomalyScore: _toDoubleOrNull(json['anomaly_score']) ?? 0.0,
      reason: '${json['reason'] ?? json['explanation'] ?? ''}',
      branchName: '${json['branch_name'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [
        employeeId,
        employeeName,
        date,
        recordedHours,
        expectedHours,
        anomalyScore,
        reason,
        branchName,
      ];
}

class StaffingAnomalyResult extends Equatable {
  const StaffingAnomalyResult({
    required this.items,
    this.isSampleData = true,
    this.dataSource = '',
    this.branchId = '',
  });

  final List<StaffingAnomalyItem> items;
  final bool isSampleData;
  final String dataSource;
  final String branchId;

  factory StaffingAnomalyResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] ?? json['anomalies'] ?? const <dynamic>[];
    if (rawItems is! List) {
      throw const FormatException('Invalid staffing anomaly items payload');
    }
    return StaffingAnomalyResult(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(StaffingAnomalyItem.fromJson)
          .toList(),
      isSampleData: json['is_sample_data'] as bool? ?? true,
      dataSource: '${json['data_source'] ?? ''}',
      branchId: '${json['branch_id'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [items, isSampleData, dataSource, branchId];
}

/// Evaluation metrics for a single ML model.
class ModelEvaluationMetric extends Equatable {
  const ModelEvaluationMetric({
    required this.modelName,
    required this.status,
    required this.isExperimental,
    this.mae,
    this.rmse,
    this.r2,
    this.datasetSource = '',
    this.lastUpdated = '',
    this.notes = '',
  });

  final String modelName;
  final String status;
  final bool isExperimental;
  final double? mae;
  final double? rmse;
  final double? r2;
  final String datasetSource;
  final String lastUpdated;
  final String notes;

  factory ModelEvaluationMetric.fromJson(Map<String, dynamic> json) {
    return ModelEvaluationMetric(
      modelName: '${json['model_name'] ?? json['name'] ?? ''}',
      status: '${json['status'] ?? 'unknown'}',
      isExperimental: json['is_experimental'] as bool? ?? true,
      mae: _toDoubleOrNull(json['mae']),
      rmse: _toDoubleOrNull(json['rmse']),
      r2: _toDoubleOrNull(json['r2']),
      datasetSource: '${json['dataset_source'] ?? ''}',
      lastUpdated: '${json['last_updated'] ?? json['trained_at'] ?? ''}',
      notes: '${json['notes'] ?? ''}',
    );
  }

  @override
  List<Object?> get props => [
        modelName,
        status,
        isExperimental,
        mae,
        rmse,
        r2,
        datasetSource,
        lastUpdated,
        notes,
      ];
}

class ModelEvaluationResult extends Equatable {
  const ModelEvaluationResult({
    required this.models,
    this.overallStatus = 'experimental',
  });

  final List<ModelEvaluationMetric> models;
  final String overallStatus;

  factory ModelEvaluationResult.fromJson(Map<String, dynamic> json) {
    final rawModels = json['models'] ?? json['evaluations'] ?? const <dynamic>[];
    if (rawModels is! List) {
      throw const FormatException('Invalid model evaluation payload');
    }
    return ModelEvaluationResult(
      models: rawModels
          .whereType<Map<String, dynamic>>()
          .map(ModelEvaluationMetric.fromJson)
          .toList(),
      overallStatus: '${json['overall_status'] ?? 'experimental'}',
    );
  }

  @override
  List<Object?> get props => [models, overallStatus];
}

double? _toDoubleOrNull(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse('$value');
}

int _toInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}
