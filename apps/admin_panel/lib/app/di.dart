import 'package:get_it/get_it.dart';
import 'package:shared/shared.dart';

import '../core/data/admin_repository.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/data/auth_repository.dart';

/// Service locator. Repositories and cubits get their clients from here,
/// so nothing builds clients by hand.
final GetIt getIt = GetIt.instance;

void setupDi() {
  getIt
    ..registerLazySingleton<FunctionsClient>(FunctionsClient.new)
    ..registerLazySingleton<Queries>(Queries.new)
    ..registerLazySingleton<AdminRepository>(AdminRepository.new)
    ..registerLazySingleton<AuthRepository>(AuthRepository.new)
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt()));
}
