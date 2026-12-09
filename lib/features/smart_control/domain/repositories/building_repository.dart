import '../../../../core/errors/result.dart';
import '../entities/building_snapshot.dart';

/// Persistence contract for the whole building profile
/// (rooms + devices + scenes).
abstract class BuildingRepository {
  /// Loads the persisted profile, seeding the default 4-bedroom layout
  /// on first run.
  Future<Result<BuildingSnapshot>> load();

  /// Persists the full snapshot (called after every mutation).
  Future<Result<void>> save(BuildingSnapshot snapshot);
}
