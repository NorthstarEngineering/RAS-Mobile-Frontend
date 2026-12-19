import '../../features/menu/data/repositories/api_item_cost_repository.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/authenticated_api.dart';
import '../../features/auth/data/repositories/api_auth_repository.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/branches/data/repositories/api_branch_repository.dart';
import '../../features/branches/domain/repositories/branch_repository.dart';
import '../../features/attendance/data/repositories/api_attendance_repository.dart';
import '../../features/employees/data/repositories/api_employee_repository.dart';
import '../../features/employees/domain/repositories/employee_repository.dart';
import '../../features/overtime/data/repositories/api_overtime_repository.dart';
import '../../features/menu/data/repositories/api_menu_repository.dart';
import '../../features/menu/domain/repositories/menu_repository.dart';
import '../../features/pricing/data/repositories/mock_pricing_repository.dart';
import '../../features/pricing/domain/repositories/pricing_repository.dart';
import '../../features/ai_analytics/data/repositories/api_ai_analytics_repository.dart';
import '../../features/ai_analytics/domain/repositories/ai_analytics_repository.dart';

final sl = GetIt.instance;
final getIt = sl;

Future<void> initServiceLocator() async {
  final preferences = await SharedPreferences.getInstance();
  // Repositories
  sl.registerLazySingleton<AuthRepository>(
    () => ApiAuthRepository(preferences: preferences),
  );
  sl.registerLazySingleton(() {
    final auth = sl<AuthRepository>();
    if (auth is! ApiAuthRepository) {
      throw StateError('API authentication is required for live repositories');
    }
    return AuthenticatedApi(auth);
  });
  sl.registerLazySingleton<BranchRepository>(
    () => ApiBranchRepository(sl<AuthenticatedApi>()),
  );
  sl.registerLazySingleton<EmployeeRepository>(
    () => ApiEmployeeRepository(sl<AuthenticatedApi>()),
  );
  sl.registerLazySingleton(
    () => ApiAttendanceRepository(sl<AuthenticatedApi>()),
  );
  sl.registerLazySingleton(() => ApiOvertimeRepository(sl<AuthenticatedApi>()));
  sl.registerLazySingleton<MenuRepository>(() {
    const configuredUrl = String.fromEnvironment(
      'RAS_MENU_API_BASE_URL',
      defaultValue: 'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
    );
    return ApiMenuRepository(
      AuthenticatedApi(
        sl<AuthenticatedApi>().auth,
        baseUrl: configuredUrl,
      ),
    );
  });
  const costUrl = String.fromEnvironment(
    'RAS_COST_API_BASE_URL',
    defaultValue: 'https://5t71dbb1rg.execute-api.eu-west-3.amazonaws.com/dev',
  );
  sl.registerLazySingleton(
    () => ApiItemCostRepository(
      AuthenticatedApi(sl<AuthenticatedApi>().auth, baseUrl: costUrl),
    ),
  );
  sl.registerLazySingleton<PricingRepository>(() => MockPricingRepository());
  sl.registerLazySingleton<AiAnalyticsRepository>(
    () => ApiAiAnalyticsRepository(sl<AuthenticatedApi>()),
  );

  // UseCases
  sl.registerLazySingleton(() => LoginUseCase(sl()));

  // BLoCs
  sl.registerLazySingleton(() => AuthBloc(loginUseCase: sl()));
}
