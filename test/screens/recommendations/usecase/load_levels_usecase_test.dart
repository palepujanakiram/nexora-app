import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/screens/recommendations/usecase/load_levels_usecase.dart';

import '../../../fakes.dart';

void main() {
  test('loads the full page when called with no query', () async {
    final repo = FakeLevelsRepository()
      ..toReturn = const LevelsPage(what: 'Elliott levels');
    final page = await LoadLevelsUseCase(repo)();

    expect(page.what, 'Elliott levels');
    expect(repo.calls, 1);
    expect(repo.lastQuery, const LevelsQuery());
  });

  test('forwards a trim and a failure from the repository', () async {
    final repo = FakeLevelsRepository();
    const query = LevelsQuery(symbols: ['NIFTY'], days: 1);
    repo.toReturn = Exception('down');

    await expectLater(LoadLevelsUseCase(repo)(query), throwsException);
    expect(repo.lastQuery, query);
  });
}
