import 'dart:convert';
import 'package:rebite/core/domain/app_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rebite/core/network/api_client.dart';
import 'package:rebite/features/home/data/api_home_repository.dart';

void main() {
  test(
    'concurrent expired requests share refresh and preserve idempotency key',
    () async {
      var refreshes = 0;
      final client = ApiClient(
        baseUrl: 'http://test/api/v1',
        client: MockClient((r) async {
          if (r.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'access_token': 'old',
                'refresh_token': 'refresh',
                'user': {'role': 'customer'},
              }),
              200,
            );
          }
          if (r.url.path.endsWith('/auth/refresh')) {
            refreshes++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return http.Response(
              jsonEncode({
                'access_token': 'new',
                'refresh_token': 'rotated',
                'user': {'role': 'customer'},
              }),
              200,
            );
          }
          if (r.headers['authorization'] == 'Bearer old') {
            return http.Response('{"error":{"code":"invalid_session"}}', 401);
          }
          expect(r.headers['authorization'], 'Bearer new');
          expect(r.headers['idempotency-key'], 'reservation');
          return http.Response('{"id":"order"}', 201);
        }),
      );
      await client.login('customer@test.local', 'password');
      await Future.wait(
        List.generate(
          2,
          (_) => client.request(
            'POST',
            '/orders',
            idempotencyKey: 'reservation',
            body: {'quantity': 1},
          ),
        ),
      );
      expect(refreshes, 1);
    },
  );
  test(
    'logout clears the local session even when server is unavailable',
    () async {
      final client = ApiClient(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/auth/login')) {
            return http.Response(
              '{"access_token":"a","refresh_token":"r","user":{}}',
              200,
            );
          }
          throw http.ClientException('offline');
        }),
      );
      await client.login('test@test.local', 'password');
      await client.logout();
      expect(client.user, isNull);
      expect(client.accessToken, isNull);
    },
  );
  test(
    'uncertain reservation retries keep key; successful next order gets new key',
    () async {
      final keys = <String?>[];
      final api = ApiClient(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/orders') && r.method == 'POST') {
            keys.add(r.headers['idempotency-key']);
            if (keys.length == 1) throw http.ClientException('response lost');
            return http.Response('{"id":"order"}', 201);
          }
          if (r.url.path.endsWith('/me')) {
            return http.Response('{"full_name":"Customer"}', 200);
          }
          if (r.url.path.endsWith('/offers')) {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'o',
                    'provider_id': 'p',
                    'title': 'Meal',
                    'unit_price_minor': 1250,
                    'available_portions': 5,
                    'fulfillment': ['pickup'],
                    'type': 'discounted',
                    'status': 'published',
                    'expires_at': DateTime.now().millisecondsSinceEpoch + 60000,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{"items":[]}', 200);
        }),
      );
      final repo = ApiHomeRepository(api);
      final meal = (await repo.load()).meals.single;
      expect(meal.price, 12.5);
      await expectLater(repo.reserve(meal), throwsA(isA<AppFailure>()));
      await repo.reserve(meal);
      await repo.reserve(meal);
      expect(keys[0], keys[1]);
      expect(keys[2], isNot(keys[1]));
    },
  );
}
