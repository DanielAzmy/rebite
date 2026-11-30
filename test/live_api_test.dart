import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/core/network/api_client.dart';
import 'package:rebite/features/home/data/api_home_repository.dart';

void main() {
  test(
    'Flutter client can login, load, favorite, reserve and cancel on localhost',
    () async {
      final api = ApiClient(baseUrl: 'http://127.0.0.1:4000/api/v1');
      try {
        await api.login('customer@rebite.local', 'RebiteLocal!2026');
        final repo = ApiHomeRepository(api);
        final catalog = await repo.load();
        expect(catalog.meals, isNotEmpty);
        final meal = catalog.meals.firstWhere(
          (m) => m.available && m.stock > 0 && m.fulfillment.contains('pickup'),
        );
        final wasSaved = repo.favorites.contains(meal.id);
        final before = repo.orders.map((o) => o.id).toSet();
        try {
          await repo.favorite(meal, true);
          await repo.reserve(meal);
          await repo.load();
          expect(repo.favorites, contains(meal.id));
          final order = repo.orders.singleWhere((o) => !before.contains(o.id));
          await repo.cancel(order);
          final detail = await api.request('GET', '/orders/${order.id}');
          expect(detail['status'], 'cancelled');
        } finally {
          await repo.favorite(meal, wasSaved);
        }
        await api.logout();
        expect(api.user, isNull);
      } finally {
        api.client.close();
      }
    },
    skip: !const bool.fromEnvironment('REBITE_LIVE_API'),
  );
}
