import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/di/service_locator.dart';
import '../../core/network/authenticated_api.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_dimens.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/error_dialog.dart';
import '../../core/widgets/rms_card.dart';
import '../auth/domain/entities/user_session.dart';
import '../auth/presentation/bloc/auth_bloc.dart';
import 'operations_api.dart';

class _ModuleMeta {
  const _ModuleMeta({
    required this.route,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String route;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

const _modules = <_ModuleMeta>[
  _ModuleMeta(
    route: 'sales',
    title: 'المبيعات والورديات',
    subtitle: 'فتح وإغلاق الورديات، تسجيل المبيعات والخصومات',
    icon: Icons.point_of_sale_rounded,
    color: AppColors.primary,
  ),
  _ModuleMeta(
    route: 'inventory',
    title: 'دليل الخامات',
    subtitle: 'استعراض خامات المطبخ المركزي وإضافة أصناف جديدة',
    icon: Icons.inventory_2_rounded,
    color: AppColors.tertiary,
  ),
  _ModuleMeta(
    route: 'stock',
    title: 'مخزون الفروع',
    subtitle: 'متابعة الأرصدة وحركات الإضافة والصرف والتسوية',
    icon: Icons.warehouse_rounded,
    color: AppColors.success,
  ),
  _ModuleMeta(
    route: 'reports',
    title: 'التقارير وسجل التدقيق',
    subtitle: 'تقارير المبيعات والمخزون والحضور وسجل التدقيق',
    icon: Icons.analytics_rounded,
    color: Color(0xFF6A1B9A),
  ),
  _ModuleMeta(
    route: 'supply',
    title: 'طلبات التوريد',
    subtitle: 'إنشاء واعتماد وشحن واستلام طلبات التوريد',
    icon: Icons.local_shipping_rounded,
    color: AppColors.warning,
  ),
  _ModuleMeta(
    route: 'transfers',
    title: 'التحويلات بين الفروع',
    subtitle: 'طلب وإرسال واستلام تحويلات الخامات بين الفروع',
    icon: Icons.swap_horiz_rounded,
    color: Color(0xFF006874),
  ),
];

_ModuleMeta? _moduleMeta(String route) {
  for (final item in _modules) {
    if (item.route == route) return item;
  }
  return null;
}

class OperationsHome extends StatelessWidget {
  const OperationsHome({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.surface,
    appBar: AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(
        'عمليات الفروع',
        style: AppTypography.headlineSm.copyWith(fontSize: 18),
      ),
    ),
    body: SafeArea(
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: _modules.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) {
          if (index == 0) {
            return RmsCard(
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryFixed,
                      borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                    ),
                    child: const Icon(
                      Icons.dashboard_customize_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'مركز إدارة العمليات التشغيلية',
                          style: AppTypography.labelMd.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'اختر القسم المطلوب لإدارة المبيعات، المخزون، التوريد، والتحويلات',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          final item = _modules[index - 1];
          return _ActionCard(
            icon: item.icon,
            accentColor: item.color,
            title: item.title,
            subtitle: item.subtitle,
            onTap: () => context.push('/operations/${item.route}'),
          );
        },
      ),
    ),
  );
}

class OperationsScreen extends StatelessWidget {
  const OperationsScreen({super.key, required this.module});
  final String module;

  @override
  Widget build(BuildContext context) {
    const supplyUrl = String.fromEnvironment(
      'RAS_SUPPLY_API_BASE_URL',
      defaultValue:
          'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
    );
    final meta = _moduleMeta(module);
    final (title, url) = switch (module) {
      'sales' => (
        'المبيعات والورديات',
        const String.fromEnvironment(
          'RAS_SALES_API_BASE_URL',
          defaultValue:
              'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
        ),
      ),
      'inventory' => ('دليل الخامات', supplyUrl),
      'stock' => (
        'مخزون الفروع',
        const String.fromEnvironment(
          'RAS_STOCK_API_BASE_URL',
          defaultValue:
              'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
        ),
      ),
      'reports' => (
        'التقارير وسجل التدقيق',
        const String.fromEnvironment(
          'RAS_REPORTS_API_BASE_URL',
          defaultValue:
              'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
        ),
      ),
      'supply' => ('طلبات التوريد', supplyUrl),
      'transfers' => (
        'التحويلات بين الفروع',
        const String.fromEnvironment(
          'RAS_TRANSFER_API_BASE_URL',
          defaultValue:
              'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
        ),
      ),
      _ => ('عمليات الفروع', ''),
    };
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          title,
          style: AppTypography.headlineSm.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(child: _body(context, url, meta)),
    );
  }

  Widget _body(BuildContext context, String url, _ModuleMeta? meta) {
    final session = sl<AuthBloc>().state.session;
    final allowed =
        session?.role == StaffRole.ceo ||
        (session?.role == StaffRole.branchManager &&
            session!.branchId.isNotEmpty);
    if (!allowed) {
      return const _StatusCard(
        icon: Icons.lock_outline_rounded,
        title: 'صلاحية غير متاحة',
        subtitle: 'العمليات متاحة للإدارة ومديري الفروع',
        color: AppColors.error,
      );
    }
    if (url.isEmpty) {
      return const _StatusCard(
        icon: Icons.cloud_off_rounded,
        title: 'الخدمة غير مهيأة',
        subtitle: 'عنوان الخدمة غير مضبوط في نسخة التطبيق',
        color: AppColors.warning,
      );
    }
    final api = OperationsApi(
      AuthenticatedApi(sl<AuthenticatedApi>().auth, baseUrl: url),
      session!,
    );
    final operations = switch (module) {
      'sales' => api.sales,
      'inventory' => api.inventory,
      'stock' => api.stock,
      'reports' => api.reports,
      'supply' => api.supply,
      'transfers' => api.transfers,
      _ => const <Operation>[],
    };

    if (operations.isEmpty) {
      return const _StatusCard(
        icon: Icons.inbox_outlined,
        title: 'لا توجد عمليات',
        subtitle: 'لم يتم العثور على عمليات متاحة لهذا القسم',
        color: AppColors.secondary,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: operations.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == 0) {
          final accent = meta?.color ?? AppColors.primary;
          return RmsCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                  ),
                  child: Icon(
                    meta?.icon ?? Icons.apps_rounded,
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meta?.title ?? 'عمليات الفروع',
                        style: AppTypography.labelMd.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta?.subtitle ??
                            'اختر العملية المطلوبة للتنفيذ أو العرض',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                  ),
                  child: Text(
                    '${operations.length} عمليات',
                    style: AppTypography.labelSm.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        final operation = operations[index - 1];
        final isMutation = operation.changesData;
        final accent = isMutation ? AppColors.primary : AppColors.tertiary;
        return _ActionCard(
          icon: _operationIcon(operation),
          accentColor: accent,
          title: operation.title,
          subtitle: _operationSubtitle(operation),
          badgeLabel: isMutation ? 'تنفيذ' : 'عرض',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => OperationForm(operation: operation),
            ),
          ),
        );
      },
    );
  }

  IconData _operationIcon(Operation operation) {
    final title = operation.title;
    if (title.contains('فتح') ||
        title.contains('إضافة') ||
        title.contains('جديد')) {
      return Icons.add_circle_outline_rounded;
    }
    if (title.contains('إغلاق') ||
        title.contains('رفض') ||
        title.contains('إلغاء')) {
      return Icons.cancel_outlined;
    }
    if (title.contains('موافقة') || title.contains('استلام')) {
      return Icons.check_circle_outline_rounded;
    }
    if (title.contains('شحن') || title.contains('إرسال')) {
      return Icons.local_shipping_outlined;
    }
    if (title.contains('تعديل') || title.contains('تسوية')) {
      return Icons.tune_rounded;
    }
    if (title.contains('صرف')) {
      return Icons.remove_circle_outline_rounded;
    }
    if (title.contains('تقرير') ||
        title.contains('ملخص') ||
        title.contains('إحصائيات')) {
      return Icons.bar_chart_rounded;
    }
    if (title.contains('سجل')) {
      return Icons.history_rounded;
    }
    if (title.contains('تسجيل بيع')) {
      return Icons.receipt_long_rounded;
    }
    return operation.changesData
        ? Icons.edit_note_rounded
        : Icons.visibility_outlined;
  }

  String _operationSubtitle(Operation operation) {
    final count = operation.fields.length;
    if (operation.changesData) {
      if (count == 0) return 'إجراء تشغيلي مباشر';
      return 'إجراء تشغيلي • $count ${count == 1 ? 'حقل' : 'حقول'} إدخال';
    }
    if (count == 0) return 'استعلام وعرض مباشر للبيانات';
    return 'استعلام وعرض البيانات • $count ${count == 1 ? 'فلتر' : 'فلاتر'}';
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badgeLabel,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
  final String? badgeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: AppRadius.xlAll,
        boxShadow: AppShadows.sm,
        border: Border.all(color: AppColors.surfaceContainerHigh),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.xlAll,
        child: InkWell(
          borderRadius: AppRadius.xlAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                  ),
                  child: Icon(icon, color: accentColor, size: 24),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: AppTypography.labelMd.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (badgeLabel != null) ...[
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusFull,
                                ),
                              ),
                              child: Text(
                                badgeLabel!,
                                style: AppTypography.labelSm.copyWith(
                                  color: accentColor,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: AppColors.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: RmsCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: AppTypography.labelMd.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                subtitle,
                style: AppTypography.bodySm.copyWith(
                  color: AppColors.secondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownOption {
  const _DropdownOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _LookupSpec {
  const _LookupSpec({
    required this.endpoint,
    required this.listKeys,
    required this.formatLabel,
  });

  final String endpoint;
  final List<String> listKeys;
  final String Function(Map<dynamic, dynamic> item) formatLabel;
}

class _LineRowEntry {
  _LineRowEntry(this.id, this.cells);

  final int id;
  final List<String> cells;
}

class OperationForm extends StatefulWidget {
  const OperationForm({super.key, required this.operation});
  final Operation operation;

  @override
  State<OperationForm> createState() => _OperationFormState();
}

class _OperationFormState extends State<OperationForm> {
  late final Map<String, String> _values = {
    for (final field in widget.operation.fields) field.key: field.initial,
  };
  final Map<String, Future<List<_DropdownOption>>> _lookups = {};
  final Map<String, List<_LineRowEntry>> _lineRows = {};
  int _nextRowId = 1;

  static final _branchSpec = _LookupSpec(
    endpoint: '/api/v1/branches',
    listKeys: const ['branches', 'data', 'items'],
    formatLabel: (row) {
      final name = '${row['name'] ?? ''}'.trim();
      final id = '${row['id'] ?? ''}'.trim();
      return name.isNotEmpty ? name : id;
    },
  );

  static final _goodSpec = _LookupSpec(
    endpoint: '/api/v1/central-kitchen/inventory/goods',
    listKeys: const ['goods', 'items', 'data'],
    formatLabel: (row) {
      final name = '${row['name'] ?? ''}'.trim();
      final sku = '${row['sku'] ?? ''}'.trim();
      final id = '${row['id'] ?? ''}'.trim();
      if (name.isNotEmpty && sku.isNotEmpty) return '$name ($sku)';
      if (name.isNotEmpty) return name;
      return id;
    },
  );

  static final _menuItemSpec = _LookupSpec(
    endpoint: '/api/v1/menu/items',
    listKeys: const ['items', 'menu_items', 'data'],
    formatLabel: (row) {
      final name = '${row['name'] ?? ''}'.trim();
      final price = row['selling_price'];
      final id = '${row['id'] ?? ''}'.trim();
      if (name.isNotEmpty && price != null && '$price'.trim().isNotEmpty) {
        return '$name ($price)';
      }
      if (name.isNotEmpty) return name;
      return id;
    },
  );

  static final _shiftSpec = _LookupSpec(
    endpoint: '/api/v1/sales/shifts',
    listKeys: const ['shifts', 'items', 'data'],
    formatLabel: (row) {
      final id = '${row['id'] ?? ''}'.trim();
      final status = '${row['status'] ?? ''}'.trim();
      return status.isNotEmpty ? '$id ($status)' : id;
    },
  );

  static final _employeeSpec = _LookupSpec(
    endpoint: '/api/v1/employees',
    listKeys: const ['employees', 'items', 'data'],
    formatLabel: (row) {
      final name = '${row['name'] ?? ''}'.trim();
      final id = '${row['id'] ?? ''}'.trim();
      return name.isNotEmpty ? name : id;
    },
  );

  static final _categorySpec = _LookupSpec(
    endpoint: '/api/v1/menu/categories',
    listKeys: const ['categories', 'items', 'data'],
    formatLabel: (row) {
      final name = '${row['name'] ?? ''}'.trim();
      final id = '${row['id'] ?? ''}'.trim();
      return name.isNotEmpty ? name : id;
    },
  );

  static const _unitDefaults = <_DropdownOption>[
    _DropdownOption(value: 'kg', label: 'كيلوجرام (kg)'),
    _DropdownOption(value: 'g', label: 'جرام (g)'),
    _DropdownOption(value: 'L', label: 'لتر (L)'),
    _DropdownOption(value: 'ml', label: 'ملليلتر (ml)'),
    _DropdownOption(value: 'pcs', label: 'قطعة (pcs)'),
    _DropdownOption(value: 'box', label: 'صندوق (box)'),
    _DropdownOption(value: 'pack', label: 'عبوة (pack)'),
  ];

  _LookupSpec? _lookupSpec(String fieldKey) => switch (fieldKey) {
    'branch_id' || 'source_branch_id' || 'dest_branch_id' => _branchSpec,
    'good_id' => _goodSpec,
    'menu_item_id' => _menuItemSpec,
    'shift_id' => _shiftSpec,
    'manager_id' => _employeeSpec,
    'category' => _categorySpec,
    _ => null,
  };

  @override
  void initState() {
    super.initState();
    for (final field in widget.operation.fields) {
      final directSpec = _lookupSpec(field.key);
      if (directSpec != null) {
        _ensureLookup(directSpec);
      }
      if (field.kind == InputKind.lines && field.columns.isNotEmpty) {
        var hasLookupColumn = false;
        for (final column in field.columns) {
          final colSpec = _lookupSpec(column.key);
          if (colSpec != null) {
            hasLookupColumn = true;
            _ensureLookup(colSpec);
          }
        }
        if (hasLookupColumn) {
          _lineRows[field.key] = _initialLineRows(field);
        }
      }
    }
  }

  List<_LineRowEntry> _initialLineRows(OperationField field) {
    final existing = field.initial
        .split('\n')
        .where((line) => line.trim().isNotEmpty)
        .map((line) {
          final parts = line.split(',');
          return _LineRowEntry(
            _nextRowId++,
            List<String>.generate(
              field.columns.length,
              (index) => index < parts.length ? parts[index].trim() : '',
            ),
          );
        })
        .toList();
    if (existing.isNotEmpty) return existing;
    return [
      _LineRowEntry(
        _nextRowId++,
        List<String>.filled(field.columns.length, ''),
      ),
    ];
  }

  Future<List<_DropdownOption>> _ensureLookup(_LookupSpec spec) =>
      _lookups.putIfAbsent(spec.endpoint, () => _fetchOptions(spec));

  void _reloadLookup(_LookupSpec spec) {
    setState(() {
      _lookups[spec.endpoint] = _fetchOptions(spec);
    });
  }

  Future<List<_DropdownOption>> _fetchOptions(_LookupSpec spec) async {
    if (!sl.isRegistered<AuthenticatedApi>()) return const [];
    final payload = await sl<AuthenticatedApi>().get(spec.endpoint);
    final rows = _extractRows(payload, spec.listKeys);
    final seen = <String>{};
    final options = <_DropdownOption>[];
    for (final row in rows) {
      final id = '${row['id'] ?? ''}'.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      options.add(_DropdownOption(value: id, label: spec.formatLabel(row)));
    }
    return options;
  }

  List<Map<dynamic, dynamic>> _extractRows(
    dynamic payload,
    List<String> preferredKeys,
  ) {
    if (payload is List) {
      return payload.whereType<Map<dynamic, dynamic>>().toList();
    }
    if (payload is Map) {
      for (final key in [
        ...preferredKeys,
        'data',
        'items',
        'results',
        'rows',
      ]) {
        final candidate = payload[key];
        if (candidate is List) {
          return candidate.whereType<Map<dynamic, dynamic>>().toList();
        }
      }
    }
    return const [];
  }

  String _cleanFieldLabel(OperationField field) =>
      field.label.replaceFirst('معرّف ', '');

  String _optionalEmptyLabel(String fieldKey) => switch (fieldKey) {
    'branch_id' || 'source_branch_id' || 'dest_branch_id' => 'كل الفروع',
    _ => 'الكل',
  };

  Widget _lookupInput(OperationField field, _LookupSpec spec, bool enabled) {
    final cleanLabel = _cleanFieldLabel(field);
    return FutureBuilder<List<_DropdownOption>>(
      future: _ensureLookup(spec),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textInput(field, enabled),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: enabled ? () => _reloadLookup(spec) : null,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text('إعادة تحميل $cleanLabel'),
                ),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: cleanLabel,
              helperText: 'جارٍ تحميل الخيارات...',
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            ),
          );
        }
        final options = snapshot.data!;
        if (options.isEmpty) {
          return _textInput(field, enabled);
        }
        final current = _values[field.key];
        final selectedValue = options.any((item) => item.value == current)
            ? current
            : field.optional
            ? ''
            : null;
        return DropdownButtonFormField<String>(
          initialValue: selectedValue,
          isExpanded: true,
          decoration: InputDecoration(labelText: cleanLabel),
          hint: Text('اختر $cleanLabel'),
          items: [
            if (field.optional)
              DropdownMenuItem(
                value: '',
                child: Text(_optionalEmptyLabel(field.key)),
              ),
            for (final option in options)
              DropdownMenuItem(
                value: option.value,
                child: Text(
                  option.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: enabled
              ? (value) => setState(() => _values[field.key] = value ?? '')
              : null,
        );
      },
    );
  }

  void _syncLinesValue(String fieldKey) {
    final rows = _lineRows[fieldKey];
    if (rows == null) return;
    _values[fieldKey] = rows
        .where((row) => row.cells.any((cell) => cell.trim().isNotEmpty))
        .map((row) => row.cells.join(','))
        .join('\n');
  }

  Widget _linesWithLookupInput(OperationField field, bool enabled) {
    final lookupColumns = <(int, OperationField, _LookupSpec)>[];
    for (var i = 0; i < field.columns.length; i++) {
      final col = field.columns[i];
      final spec = _lookupSpec(col.key);
      if (spec != null) lookupColumns.add((i, col, spec));
    }
    if (lookupColumns.isEmpty) {
      return _textInput(field, enabled);
    }

    final primaryLookup = lookupColumns.first;
    final rows = _lineRows.putIfAbsent(
      field.key,
      () => _initialLineRows(field),
    );

    return FutureBuilder<List<_DropdownOption>>(
      future: _ensureLookup(primaryLookup.$3),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textInput(field, enabled),
              const SizedBox(height: 6),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: enabled
                      ? () => _reloadLookup(primaryLookup.$3)
                      : null,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    'إعادة تحميل ${_cleanFieldLabel(primaryLookup.$2)}',
                  ),
                ),
              ),
            ],
          );
        }
        if (!snapshot.hasData) {
          return InputDecorator(
            decoration: InputDecoration(
              labelText: field.label,
              helperText: 'جارٍ تحميل الخيارات...',
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(),
            ),
          );
        }
        final options = snapshot.data!;
        if (options.isEmpty) {
          return _textInput(field, enabled);
        }

        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLow,
            borderRadius: AppRadius.xlAll,
            border: Border.all(color: AppColors.surfaceContainerHigh),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    field.label,
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: enabled
                        ? () {
                            setState(() {
                              rows.add(
                                _LineRowEntry(
                                  _nextRowId++,
                                  List<String>.filled(field.columns.length, ''),
                                ),
                              );
                            });
                          }
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('إضافة بند'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var rowIndex = 0; rowIndex < rows.length; rowIndex++) ...[
                if (rowIndex > 0) const SizedBox(height: AppSpacing.sm),
                Container(
                  key: ValueKey('line-${field.key}-${rows[rowIndex].id}'),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: AppRadius.lgAll,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'بند #${rowIndex + 1}',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (rows.length > 1)
                            IconButton(
                              onPressed: enabled
                                  ? () {
                                      setState(() {
                                        rows.removeAt(rowIndex);
                                        _syncLinesValue(field.key);
                                      });
                                    }
                                  : null,
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              tooltip: 'حذف البند',
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (
                        var colIndex = 0;
                        colIndex < field.columns.length;
                        colIndex++
                      ) ...[
                        if (colIndex > 0) const SizedBox(height: AppSpacing.sm),
                        _lineColumnWidget(
                          fieldKey: field.key,
                          column: field.columns[colIndex],
                          row: rows[rowIndex],
                          colIndex: colIndex,
                          enabled: enabled,
                          preloadedOptions: colIndex == primaryLookup.$1
                              ? options
                              : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _lineColumnWidget({
    required String fieldKey,
    required OperationField column,
    required _LineRowEntry row,
    required int colIndex,
    required bool enabled,
    List<_DropdownOption>? preloadedOptions,
  }) {
    final spec = _lookupSpec(column.key);
    final cleanLabel = _cleanFieldLabel(column);
    if (spec != null && preloadedOptions != null) {
      final current = row.cells[colIndex];
      final selectedValue =
          preloadedOptions.any((item) => item.value == current)
          ? current
          : null;
      return DropdownButtonFormField<String>(
        initialValue: selectedValue,
        isExpanded: true,
        decoration: InputDecoration(labelText: cleanLabel),
        hint: Text('اختر $cleanLabel'),
        items: [
          for (final option in preloadedOptions)
            DropdownMenuItem(
              value: option.value,
              child: Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: enabled
            ? (value) {
                setState(() {
                  row.cells[colIndex] = value ?? '';
                  _syncLinesValue(fieldKey);
                });
              }
            : null,
      );
    }

    return TextFormField(
      initialValue: row.cells[colIndex],
      enabled: enabled,
      keyboardType:
          column.kind == InputKind.positive ||
              column.kind == InputKind.nonnegative ||
              column.kind == InputKind.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: column.label),
      onChanged: (value) {
        row.cells[colIndex] = value.trim();
        _syncLinesValue(fieldKey);
      },
    );
  }

  bool _busy = false;
  bool _completed = false;
  Object? _response;
  String? _error;

  Fields _request() {
    final payload = <String, Object?>{};
    for (final field in widget.operation.fields) {
      final value = field.parse(_values[field.key] ?? '');
      if (value != null) payload[field.key] = value;
    }
    return payload;
  }

  Future<void> _submit() async {
    if (_busy || (_completed && widget.operation.changesData)) return;
    setState(() {
      _busy = true;
      _error = null;
      _response = null;
    });
    try {
      final response = await widget.operation.run(_request());
      if (!mounted) return;
      _response = response;
      _completed = true;
    } on Exception catch (error) {
      if (mounted) {
        _error = friendlyErrorMessage(error);
        await showUserErrorDialog(context, error);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final operation = widget.operation;
    final committed = _completed && operation.changesData;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          operation.title,
          style: AppTypography.headlineSm.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            RmsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final field in operation.fields)
                    _input(field, !_busy && !committed),
                  SizedBox(
                    height: AppSizes.controlHeight,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.onPrimary,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.xlAll,
                        ),
                      ),
                      onPressed: _busy || committed ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.onPrimary,
                              ),
                            )
                          : Icon(
                              operation.changesData
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.search_rounded,
                            ),
                      label: Text(
                        _busy
                            ? 'جارٍ التنفيذ…'
                            : operation.changesData
                            ? 'تأكيد العملية'
                            : 'عرض',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error case final String error) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer,
                  borderRadius: AppRadius.xlAll,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        error,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_completed) ...[
              const SizedBox(height: AppSpacing.md),
              if (operation.changesData) ...[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.successContainer,
                    borderRadius: AppRadius.xlAll,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'تم تنفيذ العملية بنجاح',
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.onSuccessContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _Result(data: _response),
            ],
          ],
        ),
      ),
    );
  }

  Widget _input(OperationField field, bool enabled) {
    if (field.key == 'unit') {
      final current = (_values[field.key] ?? '').trim();
      final value = _unitDefaults.any((o) => o.value == current)
          ? current
          : null;
      return DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: field.label,
          hintText: 'اختر وحدة القياس',
          border: const OutlineInputBorder(),
        ),
        items: _unitDefaults
            .map(
              (o) => DropdownMenuItem<String>(
                value: o.value,
                child: Text(o.label),
              ),
            )
            .toList(),
        onChanged: enabled
            ? (selected) {
                if (selected != null) {
                  setState(() => _values[field.key] = selected);
                }
              }
            : null,
      );
    }
    final spec = _lookupSpec(field.key);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: spec != null
          ? _lookupInput(field, spec, enabled)
          : field.kind == InputKind.lines &&
                field.columns.any((c) => _lookupSpec(c.key) != null)
          ? _linesWithLookupInput(field, enabled)
          : field.choices.isNotEmpty
          ? DropdownButtonFormField<String>(
              initialValue: field.initial,
              isExpanded: true,
              decoration: InputDecoration(labelText: field.label),
              items: field.choices
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text(_label(value)),
                    ),
                  )
                  .toList(),
              onChanged: enabled
                  ? (value) => setState(() => _values[field.key] = value ?? '')
                  : null,
            )
          : _textInput(field, enabled),
    );
  }

  Widget _textInput(OperationField field, bool enabled) => TextFormField(
    initialValue: field.initial,
    enabled: enabled,
    minLines: field.kind == InputKind.lines ? 3 : 1,
    maxLines: field.kind == InputKind.lines ? 7 : 1,
    decoration: InputDecoration(
      labelText: field.label,
      helperMaxLines: 3,
      helperText: field.columns.isEmpty
          ? null
          : 'كل بند في سطر. افصل الخانات بفاصلة: ${field.columns.map((column) => column.label).join('، ')}',
    ),
    onChanged: (value) => _values[field.key] = value,
  );
}

String _label(String key) =>
    const {
      '': 'الكل',
      'AVAILABLE': 'متوفر',
      'LOW': 'منخفض',
      'CRITICAL': 'حرج',
      'min_stock': 'حد الأمان',
      'max_stock': 'السعة القصوى',
      'location_code': 'مكان التخزين',
      'reorder_level': 'حد إعادة الطلب',
      'unit_cost': 'تكلفة الوحدة',
      'quantity_before': 'الرصيد قبل الحركة',
      'quantity_after': 'الرصيد بعد الحركة',
      'id': 'المعرّف',
      'name': 'الاسم',
      'code': 'الرقم',
      'sku': 'الكود',
      'status': 'الحالة',
      'items': 'البنود',
      'branch_id': 'الفرع',
      'branch_name': 'الفرع',
      'employee_id': 'الموظف',
      'employee_name': 'الموظف',
      'manager_id': 'المدير',
      'good_name': 'الخامة',
      'shift_id': 'الوردية',
      'sale_id': 'البيع',
      'request_id': 'الطلب',
      'transfer_id': 'التحويل',
      'menu_item_id': 'صنف القائمة',
      'created_at': 'تاريخ الإنشاء',
      'updated_at': 'آخر تحديث',
      'opened_at': 'وقت الفتح',
      'closed_at': 'وقت الإغلاق',
      'work_date': 'تاريخ العمل',
      'check_in_at': 'وقت الحضور',
      'check_out_at': 'وقت الانصراف',
      'good_id': 'الخامة',
      'quantity': 'الكمية',
      'requested_qty': 'الكمية المطلوبة',
      'approved_qty': 'الكمية المعتمدة',
      'received_qty': 'الكمية المستلمة',
      'unit': 'وحدة القياس',
      'unit_price': 'سعر الوحدة',
      'total_price': 'الإجمالي',
      'selling_price': 'سعر البيع',
      'cost_amount': 'التكلفة',
      'amount': 'المبلغ',
      'reason': 'السبب',
      'notes': 'ملاحظات',
      'priority': 'الأولوية',
      'type': 'النوع',
      'action': 'الإجراء',
      'is_active': 'الحالة',
      'active': 'الحالة',
      'reference_no': 'رقم المرجع',
      'source': 'المصدر',
      'payment_type': 'نظام الأجر',
      'payment_amount': 'قيمة الأجر',
      'channel': 'القناة',
      'gross_sales': 'إجمالي البيع',
      'net_sales': 'صافي البيع',
      'total_discounts': 'إجمالي الخصومات',
      'total_orders': 'عدد الطلبات',
      'source_branch_name': 'الفرع المرسل',
      'dest_branch_name': 'الفرع المستلم',
      'requested_quantity': 'الكمية المطلوبة',
      'approved_quantity': 'الكمية المعتمدة',
      'received_quantity': 'الكمية المستلمة',
      'PENDING': 'قيد المراجعة',
      'APPROVED': 'تمت الموافقة',
      'REJECTED': 'مرفوض',
      'SHIPPED': 'تم الشحن',
      'SENT': 'تم الإرسال',
      'RECEIVED': 'تم الاستلام',
      'FULFILLED': 'مكتمل',
      'OPEN': 'مفتوحة',
      'CLOSED': 'مغلقة',
      'RESTAURANT': 'داخل المطعم',
      'DELIVERY': 'توصيل',
      'NORMAL': 'عادي',
      'URGENT': 'عاجل',
      'IN': 'إضافة',
      'OUT': 'صرف',
      'ADJUSTMENT': 'تسوية',
      'ACTIVE': 'نشط',
      'INACTIVE': 'غير نشط',
      'CANCELLED': 'ملغى',
      'MANUAL': 'يدوي',
      'FINGERPRINT': 'بصمة',
      'PARTIALLY_RECEIVED': 'مستلم جزئياً',
    }[key] ??
    key.replaceAll('_', ' ');

class _Result extends StatelessWidget {
  const _Result({required this.data});
  final Object? data;

  @override
  Widget build(BuildContext context) => switch (data) {
    null => const SizedBox.shrink(),
    final List rows =>
      rows.isEmpty
          ? const RmsCard(
              child: ListTile(
                leading: Icon(Icons.inbox_outlined),
                title: Text('مفيش بيانات'),
              ),
            )
          : Column(
              children: rows
                  .map(
                    (row) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: RmsCard(child: _Result(data: row)),
                    ),
                  )
                  .toList(),
            ),
    final Map row => _ResultRecord(row: row),
    final value => Text(value.toString(), style: AppTypography.bodySm),
  };
}

class _ResultRecord extends StatelessWidget {
  const _ResultRecord({required this.row});
  final Map row;

  @override
  Widget build(BuildContext context) {
    final entries = row.entries
        .where((entry) => entry.value != null)
        .toList(growable: false);
    MapEntry? titleEntry;
    MapEntry? statusEntry;
    for (final entry in entries) {
      if (titleEntry == null &&
          const {
            'name',
            'branch_name',
            'employee_name',
            'good_name',
            'item_name',
            'code',
          }.contains(entry.key.toString())) {
        titleEntry = entry;
      }
      if (statusEntry == null &&
          const {
            'status',
            'is_active',
            'active',
          }.contains(entry.key.toString())) {
        statusEntry = entry;
      }
    }
    final bodyEntries = entries
        .where((entry) => entry != titleEntry && entry != statusEntry)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (titleEntry != null || statusEntry != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                if (titleEntry != null) ...[
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppDimens.radiusMd),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _resultValue(titleEntry.key.toString(), titleEntry.value),
                      style: AppTypography.labelMd.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                if (statusEntry != null) ...[
                  if (titleEntry != null) const SizedBox(width: AppSpacing.xs),
                  _ResultStatus(
                    value: statusEntry.value,
                    label: _label(
                      _resultValue(
                        statusEntry.key.toString(),
                        statusEntry.value,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 520 ? 2 : 1;
            final tileWidth = columns == 2
                ? (constraints.maxWidth - AppSpacing.sm) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final entry in bodyEntries)
                  SizedBox(
                    width: tileWidth,
                    child: _ResultField(
                      label: _label(entry.key.toString()),
                      value: entry.value,
                      fieldKey: entry.key.toString(),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ResultField extends StatelessWidget {
  const _ResultField({
    required this.label,
    required this.value,
    required this.fieldKey,
  });

  final String label;
  final Object? value;
  final String fieldKey;

  @override
  Widget build(BuildContext context) {
    final nested = value is Map || value is List;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppDimens.radiusMd),
        border: Border.all(color: AppColors.surfaceContainer),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSm.copyWith(color: AppColors.secondary),
          ),
          const SizedBox(height: 2),
          if (nested)
            _Result(data: value)
          else
            SelectableText(
              _resultValue(fieldKey, value),
              style: AppTypography.bodySm.copyWith(
                color: AppColors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _ResultStatus extends StatelessWidget {
  const _ResultStatus({required this.value, required this.label});

  final Object? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = '${value ?? ''}'.toUpperCase();
    final positive = const {
      'ACTIVE',
      'TRUE',
      'APPROVED',
      'CLOSED',
      'RECEIVED',
    }.contains(normalized);
    final negative = const {
      'FALSE',
      'INACTIVE',
      'REJECTED',
      'CANCELLED',
    }.contains(normalized);
    final color = positive
        ? AppColors.success
        : negative
        ? AppColors.error
        : AppColors.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDimens.radiusFull),
      ),
      child: Text(
        label,
        style: AppTypography.labelSm.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

String _resultValue(String key, Object? value) {
  if (value == null) return '—';
  if (value is bool) return value ? 'نعم' : 'لا';
  final raw = value.toString();
  final parsedDate = DateTime.tryParse(raw);
  if (parsedDate != null && raw.contains('T')) {
    final local = parsedDate.toLocal();
    final date =
        '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/${local.year}';
    if (raw.length > 10) {
      return '$date ${local.hour.toString().padLeft(2, '0')}:'
          '${local.minute.toString().padLeft(2, '0')}';
    }
    return date;
  }
  if (key == 'id' || key.endsWith('_id')) {
    return raw.length > 16
        ? '${raw.substring(0, 8)}…${raw.substring(raw.length - 4)}'
        : raw;
  }
  return _label(raw);
}
