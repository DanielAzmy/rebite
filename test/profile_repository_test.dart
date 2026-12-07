import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rebite/core/network/api_client.dart';
import 'package:rebite/features/profile/data/api_profile_repository.dart';
import 'package:rebite/features/home/data/api_home_repository.dart';
import 'package:rebite/features/home/domain/home_catalog.dart';

void main() {
  test(
    'profiles load their own photo and never carry it into the next account',
    () async {
      var first = true;
      final api = ApiClient(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/me')) {
            return http.Response(
              jsonEncode({
                'full_name': first ? 'First' : 'Second',
                'email': 'test@example.com',
                if (first) 'photo_file_id': 'first-photo',
              }),
              200,
            );
          }
          expect(r.url.path.endsWith('/media/first-photo'), isTrue);
          return http.Response.bytes([1, 2, 3], 200);
        }),
      );
      final repository = ApiProfileRepository(api);
      expect((await repository.load()).photo, [1, 2, 3]);
      first = false;
      final second = await repository.load();
      expect(second.name, 'Second');
      expect(second.photo, isNull);
    },
  );
  test(
    'checkout submits quantity, delivery address and total payment method',
    () async {
      final bodies = <Map<String, dynamic>>[];
      final keys = <String?>[];
      final api = ApiClient(
        client: MockClient((r) async {
          bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
          keys.add(r.headers['idempotency-key']);
          return http.Response('{"id":"created"}', 201);
        }),
      );
      final repository = ApiHomeRepository(api);
      const meal = HomeMeal(
        id: 'meal',
        title: 'Meal',
        restaurant: NearbyRestaurant('Kitchen', '', ''),
        category: MealCategory.all,
        photo: '',
        price: 15,
        originalPrice: 0,
        stock: 5,
        pickup: 'Branch',
        fulfillment: ['delivery'],
      );
      await repository.reserve(
        meal,
        quantity: 3,
        fulfillment: 'delivery',
        address: ' 12 Test Street ',
      );
      expect(bodies.single['quantity'], 3);
      expect(bodies.single['fulfillment'], 'delivery');
      expect(bodies.single['delivery_address'], '12 Test Street');
      expect(bodies.single['payment_method'], 'cash');
      await repository.reserve(
        meal,
        quantity: 2,
        fulfillment: 'delivery',
        address: '12 Test Street',
      );
      expect(keys[0], isNot(keys[1]));
    },
  );
}
