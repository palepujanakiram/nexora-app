import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nexora_app/common/data/repositories/server/server_levels_repository.dart';
import 'package:nexora_app/common/domain/entities/levels_page.dart';
import 'package:nexora_app/common/error/exceptions.dart';

import 'fake_server.dart';

void main() {
  Map<String, Object?> row(String id) => {
    'id': id,
    'symbol': 'NIFTY',
    'tf': '15m',
    'side': 'bull',
  };

  test(
    'calls GET /levels with no query string and only the access token',
    () async {
      final fake = FakeServer({
        'GET /levels': (_) => {
          'levels': [row('a')],
          'total': 1,
          'asOf': '2026-12-05T10:15:00+05:30',
        },
      });

      final page = await ServerLevelsRepository(fake.api()).fetch();

      final request = fake.requests.single;
      expect(request.url.path, '/levels');
      expect(request.url.hasQuery, isFalse);
      expect(request.headers['Authorization'], 'Bearer tok');
      expect(request.headers.containsKey('x-api-key'), isFalse);
      expect(page.levels.single.id, 'a');
      expect(page.levels.single.side, LevelSide.bull);
    },
  );

  test(
    'sends only the trims it was given and does not follow a pinned offset',
    () async {
      const query = LevelsQuery(
        symbols: ['NIFTY', 'SENSEX'],
        timeframes: ['15m', '3m'],
        days: 2,
        day: '2026-12-04',
        shape: LevelsShape.nested,
        onlyPossibleTargets: true,
        offset: 0,
        limit: 1,
      );
      final fake = FakeServer({
        'GET /levels?${query.query}': (_) => {
          'levels': [row('only')],
          'nextOffset': 1,
          'total': 5,
        },
      });

      final page = await ServerLevelsRepository(fake.api()).fetch(query);

      expect(fake.requests.single.url.query, query.query);
      expect(page.levels.single.id, 'only');
      expect(page.nextOffset, 1);
    },
  );

  test('follows nextOffset until the vendor page is complete', () async {
    final fake = FakeServer({
      'GET /levels': (req) {
        final offset =
            int.tryParse(req.url.queryParameters['offset'] ?? '') ?? 0;
        if (offset == 0) {
          return {
            'levels': [row('a')],
            'offset': 0,
            'total': 2,
            'nextOffset': 1,
          };
        }
        return {
          'levels': [row('b')],
          'offset': 1,
          'nextOffset': null,
        };
      },
    });

    final page = await ServerLevelsRepository(fake.api()).fetch();

    expect(fake.requests, hasLength(2));
    expect(fake.requests.last.url.query, 'offset=1');
    expect(page.levels.map((l) => l.id), ['a', 'b']);
    expect(page.total, 2);
    expect(page.nextOffset, isNull);
    expect(page.what, isNull);
  });

  test('keeps a later page total and stops on an empty page', () async {
    final fake = FakeServer({
      'GET /levels': (req) {
        final offset =
            int.tryParse(req.url.queryParameters['offset'] ?? '') ?? 0;
        if (offset == 0) {
          return {
            'levels': [row('a')],
            'offset': 0,
            'nextOffset': 1,
          };
        }
        return {
          'levels': <Object?>[],
          'offset': 1,
          'total': 9,
          'nextOffset': 2,
        };
      },
    });

    final page = await ServerLevelsRepository(fake.api()).fetch();

    expect(page.levels.map((l) => l.id), ['a']);
    expect(page.total, 9);
    expect(page.nextOffset, isNull);
  });

  test('stops when the next cursor does not advance', () async {
    final fake = FakeServer({
      'GET /levels': (req) {
        final offset =
            int.tryParse(req.url.queryParameters['offset'] ?? '') ?? 0;
        return {
          'levels': [row('$offset')],
          'offset': offset,
          'nextOffset': offset == 0 ? 5 : 5,
        };
      },
    });

    final page = await ServerLevelsRepository(fake.api()).fetch();

    expect(fake.requests, hasLength(2));
    expect(page.levels.map((l) => l.id), ['0', '5']);
    expect(page.nextOffset, isNull);
  });

  test(
    'stops after maxPages and reports the cursor it did not fetch',
    () async {
      final fake = FakeServer({
        'GET /levels': (req) {
          final offset =
              int.tryParse(req.url.queryParameters['offset'] ?? '') ?? 0;
          return {
            'levels': [row('$offset')],
            'offset': offset,
            'total': 99,
            'nextOffset': offset + 1,
          };
        },
      });

      final page = await ServerLevelsRepository(
        fake.api(),
        maxPages: 1,
      ).fetch();

      expect(fake.requests, hasLength(2));
      expect(page.levels.map((l) => l.id), ['0', '1']);
      expect(page.nextOffset, 2);
      expect(page.total, 99);
    },
  );

  test(
    'does not follow when the first page is empty or paging is turned off',
    () async {
      final empty = FakeServer({
        'GET /levels': (_) => {'levels': <Object?>[], 'nextOffset': 10},
      });
      expect(
        (await ServerLevelsRepository(empty.api()).fetch()).nextOffset,
        10,
      );
      expect(empty.requests, hasLength(1));

      final capped = FakeServer({
        'GET /levels': (_) => {
          'levels': [row('a')],
          'nextOffset': 1,
          'total': 4,
        },
      });
      final page = await ServerLevelsRepository(
        capped.api(),
        maxPages: 0,
      ).fetch();
      expect(capped.requests, hasLength(1));
      expect(page.nextOffset, 1);

      final done = FakeServer({
        'GET /levels': (_) => {
          'levels': [row('a')],
          'total': 1,
          'nextOffset': 9,
        },
      });
      expect(
        (await ServerLevelsRepository(done.api()).fetch()).levels.single.id,
        'a',
      );
      expect(done.requests, hasLength(1));
    },
  );

  test('a 503 from the server surfaces as a ServerApiException', () async {
    final fake = FakeServer({
      'GET /levels': (_) => http.Response(
        jsonEncode({
          'error': {
            'code': 'levels_not_configured',
            'message': 'The levels feed is not configured on this server.',
          },
        }),
        503,
      ),
    });

    await expectLater(
      ServerLevelsRepository(fake.api()).fetch(),
      throwsA(
        isA<ServerApiException>()
            .having(
              (e) => e.message,
              'message',
              'The levels feed is not configured on this server.',
            )
            .having((e) => e.code, 'code', 'levels_not_configured'),
      ),
    );
  });
}
