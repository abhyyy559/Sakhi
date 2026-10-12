import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/repositories/health_connect_repository.dart';

part 'health_connect_providers.g.dart';

/// Display-only Health Connect context for [day] (local calendar day).
///
/// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
/// after a reconcile or a permission change.
@riverpod
Future<HealthConnectDayContext> healthConnectDayContext(Ref ref, DateTime day) {
  return ref.watch(healthConnectRepositoryProvider).dayContext(day);
}
