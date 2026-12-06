import '../../../domain/entities/levels_page.dart';
import '../../../domain/repositories/levels_repository.dart';
import '../../datasources/remote/nexora_server_api.dart';
import '../../models/levels_page_model.dart';

/// Elliott levels, read through nexora-backend's `GET /levels`. The vendor key
/// stays on that server. This client sends the signed-in access token only,
/// the same as every other authenticated call.
class ServerLevelsRepository implements LevelsRepository {
  ServerLevelsRepository(this._api, {this.maxPages = 20});

  final NexoraServerApi _api;

  /// How many further pages to follow after the first. The vendor page is
  /// 2000 rows, so 20 pages is 40,000 rows.
  final int maxPages;

  @override
  Future<LevelsPage> fetch([LevelsQuery query = const LevelsQuery()]) async {
    final first = await _one(query);
    // A caller who set offset asked for that slice alone. An empty first page
    // has nothing to append.
    if (query.offset != null ||
        !first.hasMore ||
        first.levels.isEmpty ||
        maxPages <= 0) {
      return first;
    }

    final levels = [...first.levels];
    final seen = <int>{first.offset};
    var next = first.nextOffset;
    var total = first.total;
    var pages = 0;
    while (next != null && pages < maxPages && seen.add(next)) {
      final page = await _one(query.copyWith(offset: next));
      pages++;
      if (page.total != null) total = page.total;
      if (page.levels.isEmpty) {
        return first.withLevels(levels, null, total: total);
      }
      levels.addAll(page.levels);
      next = page.nextOffset;
    }
    final stalled = next != null && seen.contains(next);
    return first.withLevels(levels, stalled ? null : next, total: total);
  }

  Future<LevelsPage> _one(LevelsQuery query) async {
    final path = query.query == null ? '/levels' : '/levels?${query.query}';
    return LevelsPageModel.fromJson(await _api.get(path));
  }
}
