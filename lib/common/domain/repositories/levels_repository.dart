import '../entities/levels_page.dart';

/// Elliott levels for NIFTY and SENSEX, including option-premium readings.
/// The vendor key stays on the server. This client sends only the signed-in
/// access token.
abstract interface class LevelsRepository {
  /// [query] defaults to nothing, which is `GET /levels` with no query string:
  /// the vendor's own full levels page. Extra pages (`nextOffset`) are followed
  /// until that page is complete, unless [query] already pins an offset.
  Future<LevelsPage> fetch([LevelsQuery query = const LevelsQuery()]);
}
