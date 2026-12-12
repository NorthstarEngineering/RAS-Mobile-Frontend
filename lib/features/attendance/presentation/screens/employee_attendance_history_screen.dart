import 'package:flutter/material.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/network/authenticated_api.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_typography.dart';

class EmployeeAttendanceHistoryScreen extends StatefulWidget {
  final String? employeeName;

  const EmployeeAttendanceHistoryScreen({super.key, this.employeeName});

  @override
  State<EmployeeAttendanceHistoryScreen> createState() =>
      _EmployeeAttendanceHistoryScreenState();
}

class _EmployeeAttendanceHistoryScreenState
    extends State<EmployeeAttendanceHistoryScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<_AttendanceHistoryEntry> _records = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    if (!sl.isRegistered<AuthenticatedApi>()) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'خدمة الاتصال بالخادم غير مفعلة';
      });
      return;
    }

    try {
      final data = await sl<AuthenticatedApi>().get('/api/v1/attendance/history');
      final entries = _parseHistory(data);
      if (!mounted) return;
      setState(() {
        _records = entries;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'تعذر تحميل سجل الحضور التاريخي: $error';
      });
    }
  }

  List<_AttendanceHistoryEntry> _parseHistory(dynamic data) {
    final dynamic rawList = data is List
        ? data
        : data is Map
        ? (data['records'] ??
              data['history'] ??
              data['attendance'] ??
              data['items'] ??
              data['data'])
        : null;
    if (rawList is! List) return const [];
    return rawList.whereType<Map>().map(_AttendanceHistoryEntry.fromJson).toList();
  }

  @override
  Widget build(BuildContext context) {
    final displayName =
        widget.employeeName ??
        _records.map((r) => r.employeeName).firstWhere(
          (name) => name != null && name.isNotEmpty,
          orElse: () => null,
        ) ??
        'سجل حضور الطاقم';

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('سجل الحضور التاريخي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث السجل',
            onPressed: _isLoading ? null : _loadHistory,
          ),
        ],
      ),
      body: _buildBody(displayName),
    );
  }

  Widget _buildBody(String displayName) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.paddingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppColors.error,
              ),
              const SizedBox(height: AppDimens.paddingMd),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: AppDimens.paddingMd),
              ElevatedButton.icon(
                onPressed: _loadHistory,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      );
    }

    if (_records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.paddingLg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.event_busy_outlined,
                size: 48,
                color: AppColors.secondary,
              ),
              const SizedBox(height: AppDimens.paddingMd),
              Text(
                'لا توجد سجلات حضور تاريخية حالياً',
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd.copyWith(color: AppColors.secondary),
              ),
              const SizedBox(height: AppDimens.paddingMd),
              OutlinedButton.icon(
                onPressed: _loadHistory,
                icon: const Icon(Icons.refresh),
                label: const Text('تحديث'),
              ),
            ],
          ),
        ),
      );
    }

    final totalRecords = _records.length;
    final activeShifts = _records.where((r) => !r.isOff).toList();
    final completedCount = activeShifts.where((r) => !r.isAbsent).length;
    final onTimeCount = activeShifts
        .where((r) => !r.isLate && !r.isAbsent)
        .length;
    final punctualityRate = activeShifts.isEmpty
        ? 0.0
        : (onTimeCount / activeShifts.length) * 100;
    final totalDelayMinutes = _records.fold<int>(
      0,
      (sum, r) => sum + r.delayMinutes,
    );
    final totalDeductions = _records.fold<double>(
      0,
      (sum, r) => sum + r.deductionAmount,
    );
    final deductionsCount = _records
        .where((r) => r.deductionAmount > 0)
        .length;

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppDimens.paddingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Employee Context Bar
            Container(
              padding: const EdgeInsets.all(AppDimens.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x06000000),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.badge_outlined,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppDimens.paddingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: AppTypography.labelMd.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'إجمالي السجلات المحملة: $totalRecords',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.secondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimens.paddingMd),

            // 4-Grid Metrics
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    'الورديات المسجلة',
                    '$completedCount',
                    '/ $totalRecords سجل',
                    AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    'نسبة الانضباط',
                    '${punctualityRate.toStringAsFixed(1)}%',
                    'التزام المواعيد',
                    const Color(0xFF2E8B2E),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    'دقائق التأخير',
                    '$totalDelayMinutes د',
                    'إجمالي السجلات',
                    AppColors.error,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricTile(
                    'إجمالي الخصومات',
                    '${totalDeductions.toStringAsFixed(0)} ج.م',
                    '$deductionsCount خصم مسجل',
                    AppColors.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.paddingLg),

            // Daily records
            Text(
              'سجل البصمات اليومي',
              style: AppTypography.headlineSm.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: AppDimens.paddingSm),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _records.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final day = _records[index];
                return Container(
                  padding: const EdgeInsets.all(AppDimens.paddingMd),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(AppDimens.radiusXl),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x06000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              day.date,
                              style: AppTypography.labelMd.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (day.employeeName != null &&
                                day.employeeName!.isNotEmpty &&
                                widget.employeeName == null) ...[
                              const SizedBox(height: 2),
                              Text(
                                day.employeeName!,
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.secondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 2),
                            if (!day.isOff)
                              Text(
                                '${day.checkIn} - ${day.checkOut}',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.secondary,
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                ),
                              )
                            else
                              Text(
                                'عطلة مجدولة',
                                style: AppTypography.bodySm.copyWith(
                                  color: AppColors.secondary,
                                  fontSize: 11,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: day.isLate || day.isAbsent
                                  ? AppColors.errorContainer
                                  : day.isOff
                                  ? AppColors.surfaceContainerHigh
                                  : const Color(0xFFEAF5EA),
                              borderRadius: BorderRadius.circular(
                                AppDimens.radiusFull,
                              ),
                            ),
                            child: Text(
                              day.statusLabel,
                              style: AppTypography.labelSm.copyWith(
                                color: day.isLate || day.isAbsent
                                    ? AppColors.onErrorContainer
                                    : day.isOff
                                    ? AppColors.secondary
                                    : const Color(0xFF2E8B2E),
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          if (day.deductionAmount > 0) ...[
                            const SizedBox(height: 2),
                            Text(
                              'خصم: ${day.deductionAmount.toStringAsFixed(0)} ج.م',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, String sub, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppDimens.radiusXl),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.secondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTypography.headlineSm.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  sub,
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.secondary,
                    fontSize: 10,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceHistoryEntry {
  const _AttendanceHistoryEntry({
    required this.date,
    required this.employeeName,
    required this.checkIn,
    required this.checkOut,
    required this.delayMinutes,
    required this.deductionAmount,
    required this.statusLabel,
    required this.isLate,
    required this.isAbsent,
    required this.isOff,
  });

  final String date;
  final String? employeeName;
  final String checkIn;
  final String checkOut;
  final int delayMinutes;
  final double deductionAmount;
  final String statusLabel;
  final bool isLate;
  final bool isAbsent;
  final bool isOff;

  factory _AttendanceHistoryEntry.fromJson(Map value) {
    final rawDate =
        value['work_date'] ??
        value['date'] ??
        value['attendance_date'] ??
        value['created_at'] ??
        '';
    final rawCheckIn =
        value['check_in'] ??
        value['check_in_time'] ??
        value['checkIn'] ??
        value['check_in_at'];
    final rawCheckOut =
        value['check_out'] ??
        value['check_out_time'] ??
        value['checkOut'] ??
        value['check_out_at'];
    final rawStatus = '${value['status'] ?? ''}'.toLowerCase();
    final delayMinutes =
        (value['delay_minutes'] as num?)?.toInt() ??
        (value['late_minutes'] as num?)?.toInt() ??
        (value['delayMinutes'] as num?)?.toInt() ??
        0;
    final deductionAmount =
        (value['deduction_amount'] as num?)?.toDouble() ??
        (value['deduction'] as num?)?.toDouble() ??
        (value['deductionAmount'] as num?)?.toDouble() ??
        0.0;
    final rawEmployee =
        value['employee_name'] ??
        value['employeeName'] ??
        value['employee_id'];

    final isOff =
        rawStatus == 'off' || rawStatus == 'day_off' || rawStatus == 'holiday';
    final isAbsent = rawStatus == 'absent';
    final isLate = !isOff && !isAbsent && (delayMinutes > 0 || rawStatus == 'late');

    final statusLabel = isOff
        ? 'راحة أسبوعية'
        : isAbsent
        ? 'غياب'
        : isLate
        ? (delayMinutes > 0 ? 'تأخير $delayMinutes دقيقة' : 'متأخر')
        : 'حضور منضبط';

    return _AttendanceHistoryEntry(
      date: _formatDate('$rawDate'),
      employeeName: rawEmployee == null ? null : '$rawEmployee',
      checkIn: _formatTime(rawCheckIn),
      checkOut: _formatTime(rawCheckOut),
      delayMinutes: delayMinutes,
      deductionAmount: deductionAmount,
      statusLabel: statusLabel,
      isLate: isLate,
      isAbsent: isAbsent,
      isOff: isOff,
    );
  }

  static String _formatDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '-';
    final tIdx = trimmed.indexOf('T');
    return tIdx > 0 ? trimmed.substring(0, tIdx) : trimmed;
  }

  static String _formatTime(dynamic raw) {
    if (raw == null) return '-';
    final trimmed = '$raw'.trim();
    if (trimmed.isEmpty || trimmed == 'null') return '-';
    final parsed = DateTime.tryParse(trimmed);
    if (parsed != null) {
      final local = parsed.toLocal();
      final hh = local.hour.toString().padLeft(2, '0');
      final mm = local.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    return trimmed;
  }
}
