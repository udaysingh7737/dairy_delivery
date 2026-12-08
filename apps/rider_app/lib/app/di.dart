import 'package:get_it/get_it.dart';
import 'package:shared/shared.dart';

import '../core/db/rider_db.dart';
import '../core/device_clock.dart';
import '../features/auth/cubit/auth_cubit.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/delivery/data/delivery_recorder.dart';
import '../features/delivery/data/location_service.dart';
import '../features/delivery/data/photo_service.dart';
import '../features/shift/cubit/shift_cubit.dart';
import '../features/shift/data/shift_repository.dart';
import '../features/sync/data/sync_api.dart';
import '../features/sync/data/sync_engine.dart';
import '../features/sync/data/sync_scheduler.dart';

/// Service locator: builds clients, the local database and app-wide cubits once.
final GetIt getIt = GetIt.instance;

void setupDi() {
  getIt
    ..registerLazySingleton<FunctionsClient>(FunctionsClient.new)
    ..registerLazySingleton<Queries>(Queries.new)
    ..registerLazySingleton<RiderDb>(RiderDb.open)
    ..registerLazySingleton<DeviceClock>(DeviceClock.new)
    ..registerLazySingleton<AuthRepository>(AuthRepository.new)
    ..registerLazySingleton<AuthCubit>(() => AuthCubit(getIt()))
    ..registerLazySingleton<ShiftRepository>(() => ShiftRepository(db: getIt(), functions: getIt(), queries: getIt(), clock: getIt()))
    // Today's shift, shared by the summary and route screens.
    ..registerLazySingleton<LocationService>(LocationService.new)
    ..registerLazySingleton<PhotoService>(PhotoService.new)
    ..registerLazySingleton<DeliveryRecorder>(() => DeliveryRecorder(db: getIt(), clock: getIt(), location: getIt()))
    ..registerLazySingleton<SyncApi>(() => SupabaseSyncApi(getIt()))
    ..registerLazySingleton<SyncEngine>(() => SyncEngine(db: getIt(), api: getIt()))
    ..registerLazySingleton<SyncScheduler>(() => SyncScheduler(engine: getIt(), recorder: getIt()))
    ..registerLazySingleton<ShiftCubit>(() => ShiftCubit(db: getIt(), repo: getIt(), clock: getIt()));
}
