import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:n42_chat/src/data/datasources/points/points_api_datasource.dart';

void main() {
  test(
    'manual check-in sends no price and refreshes the account token',
    () async {
      var token = 'first';
      final api = PointsApiDatasource(
        baseUrl: 'https://m.si46.world/n42/community',
        getAccessToken: () => token,
        httpClient: MockClient((request) async {
          expect(request.url.path, '/n42/community/api/points/check-in');
          expect(request.headers['Authorization'], 'Bearer $token');
          expect(request.followRedirects, isFalse);
          expect(jsonDecode(request.body), {'roomId': '!g', 'userId': '@u:s'});
          return switch (token) {
            'first' => http.Response('{"credited":true}', 201),
            'second' => http.Response('{"credited":false}', 200),
            _ => http.Response('{}', 403),
          };
        }),
      );
      addTearDown(api.dispose);
      expect(await api.checkIn('@u:s', '!g'), isTrue);
      token = 'second';
      expect(await api.checkIn('@u:s', '!g'), isFalse);
      token = 'revoked';
      await expectLater(api.checkIn('@u:s', '!g'), throwsException);
    },
  );
}
