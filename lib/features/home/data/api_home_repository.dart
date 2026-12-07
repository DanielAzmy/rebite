import 'dart:typed_data';
import 'dart:convert';
import '../../../core/network/api_client.dart';
import '../domain/home_catalog.dart';
import '../domain/customer_repository.dart';
import '../../../core/domain/account.dart';
import '../../../core/network/domain_mapping.dart';

class ApiHomeRepository implements CustomerRepository {
  ApiHomeRepository(this._api);
  final ApiClient _api;
  @override
  Account? get account =>
      _api.user == null ? null : accountFromJson(_api.user!);
  @override
  Set<String> favorites = {};
  @override
  List<Order> orders = [];
  @override
  List<String> notifications = [];
  final _keys = <String, String>{};
  @override
  Future<HomeCatalog> load() => domainCall(() async {
    final results = await Future.wait([
      _api.request('GET', '/offers?limit=100'),
      _api.request('GET', '/me/favorites'),
      _api.request('GET', '/orders'),
      _api.request('GET', '/notifications'),
      _api.request('GET', '/me'),
    ]);
    _api.user = results[4];
    favorites = (results[1]['items'] as List)
        .map((o) => o['id'] as String)
        .toSet();
    orders = [
      for (final order in results[2]['items'] as List)
        orderFromJson(Map<String, dynamic>.from(order)),
    ];
    notifications = [
      for (final n in results[3]['items'] as List)
        (n['title'] ?? n['message'] ?? '').toString(),
    ];
    final restaurants = <String, NearbyRestaurant>{};
    final offers = <String, Map<String, dynamic>>{};
    for (final o in [
      ...results[1]['items'] as List,
      ...results[0]['items'] as List,
    ]) {
      offers[o['id'] as String] = Map<String, dynamic>.from(o);
    }
    final meals = await Future.wait(
      offers.values.map((o) async {
        final restaurant = restaurants.putIfAbsent(
          o['provider_id'] as String,
          () => NearbyRestaurant(
            o['provider_name'] as String? ?? 'مقدم الطعام',
            o['city_id'] as String? ?? '',
            '',
          ),
        );
        return HomeMeal(
          id: o['id'] as String,
          title: o['title'] as String,
          restaurant: restaurant,
          category: o['category_id'] == 'bakery'
              ? MealCategory.bakery
              : MealCategory.all,
          photo: '',
          imageBytes: o['photo_file_id'] == null
              ? null
              : await _api
                    .imageBytes(o['photo_file_id'] as String)
                    .onError((_, _) => Uint8List(0)),
          price: (o['unit_price_minor'] as num) / 100,
          originalPrice: 0,
          stock: o['available_portions'] as int,
          pickup: o['pickup_address'] as String? ?? '',
          fulfillment: List<String>.from(o['fulfillment']),
          donation: o['type'] == 'donation',
          available:
              o['status'] == 'published' &&
              (o['expires_at'] as num) > DateTime.now().millisecondsSinceEpoch,
        );
      }),
    );
    return HomeCatalog(restaurants.values.toList(), meals);
  });

  @override
  Future<void> favorite(HomeMeal meal, bool save) => domainCall(() async {
    await _api.request(save ? 'PUT' : 'DELETE', '/me/favorites/${meal.id}');
    if (save) {
      favorites.add(meal.id);
    } else {
      favorites.remove(meal.id);
    }
  });

  @override
  Future<void> reserve(
    HomeMeal meal, {
    int quantity = 1,
    String fulfillment = 'pickup',
    String? address,
  }) => domainCall(() async {
    final selection = jsonEncode([
      meal.id,
      quantity,
      fulfillment,
      address?.trim(),
    ]);
    final key = _keys.putIfAbsent(selection, ApiClient.newKey);
    try {
      await _api.request(
        'POST',
        '/orders',
        idempotencyKey: key,
        body: {
          'offer_id': meal.id,
          'quantity': quantity,
          'fulfillment': fulfillment,
          if (fulfillment == 'delivery') 'delivery_address': address?.trim(),
          'payment_method': meal.donation ? 'none' : 'cash',
        },
      );
      _keys.remove(selection);
    } on ApiException catch (e) {
      if (e.status >= 400 && e.status < 500) _keys.remove(selection);
      rethrow;
    }
  });
  @override
  Future<void> cancel(Order order) => domainCall(() async {
    await _api.request(
      'POST',
      '/orders/${order.id}/transitions',
      body: {'action': 'cancel', 'expected_status': order.status},
    );
  });
  @override
  Future<void> logout() => domainCall(_api.logout);
}
