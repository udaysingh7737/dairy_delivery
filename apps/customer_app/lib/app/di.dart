import 'package:get_it/get_it.dart';
import 'package:shared/shared.dart';

import '../core/data/customer_repository.dart';
import '../core/device_id.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/notifications/data/delivered_watcher.dart';

/// Service locator: one place that builds clients and repositories.
/// Cubits that live for one screen are created in that screen's BlocProvider.
final GetIt getIt = GetIt.instance;

void setupDi() {
  getIt
    ..registerLazySingleton<FunctionsClient>(FunctionsClient.new)
    ..registerLazySingleton<Queries>(Queries.new)
    ..registerLazySingleton<DeviceId>(DeviceId.new)
    ..registerLazySingleton<CustomerRepository>(CustomerRepository.new)
    ..registerLazySingleton<AuthRepository>(() => AuthRepository(functions: getIt(), deviceId: getIt()))
    ..registerLazySingleton<DeliveredWatcher>(() => DeliveredWatcher(getIt()))
    // App-wide session: the router guard listens to it.
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt()));
}
