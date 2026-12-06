import '../../../common/domain/entities/levels_page.dart';
import '../../../common/domain/repositories/levels_repository.dart';

class LoadLevelsUseCase {
  const LoadLevelsUseCase(this._levels);

  final LevelsRepository _levels;

  /// No query: the vendor's full levels page.
  Future<LevelsPage> call([LevelsQuery query = const LevelsQuery()]) =>
      _levels.fetch(query);
}
