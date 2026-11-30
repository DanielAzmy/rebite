import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/core/network/api_client.dart';
import 'package:rebite/features/account/data/api_account_repository.dart';
import 'package:rebite/features/account/domain/provider_offer.dart';
import 'package:rebite/features/home/data/api_home_repository.dart';

void main() {
  test(
    'provider photo, create, edit, pause and resume reach the customer API',
    () async {
      final api = ApiClient(baseUrl: 'http://127.0.0.1:4000/api/v1');
      final customer = ApiClient(baseUrl: 'http://127.0.0.1:4000/api/v1');
      ProviderOffer? created;
      final repository = ApiAccountRepository(api);
      try {
        await api.login('provider@rebite.local', 'RebiteLocal!2026');
        await customer.login('customer@rebite.local', 'RebiteLocal!2026');
        final options = await repository.offerOptions();
        expect(options.categories, isNotEmpty);
        final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
        );
        final photo = await repository.uploadPhoto(OfferPhoto('meal.png', png));
        final title = 'Dashboard test ${DateTime.now().millisecondsSinceEpoch}';
        OfferDraft draft(int quantity) => OfferDraft(
          title: title,
          description: 'Integration test',
          donation: false,
          portions: quantity,
          priceMinor: 1250,
          category: 'meals',
          city: 'cairo',
          preparedAt: DateTime.now(),
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          address: 'Cairo',
          photoId: photo,
        );
        await repository.saveOffer(draft(3));
        created = (await repository.load()).offers.singleWhere(
          (o) => o.draft.title == title,
        );
        final meals = ApiHomeRepository(customer);
        final visible = (await meals.load()).meals.singleWhere(
          (o) => o.id == created!.id,
        );
        expect(visible.imageBytes, png);
        expect(visible.price, 12.5);
        await repository.saveOffer(draft(7), id: created.id);
        expect(
          (await repository.load()).offers
              .singleWhere((o) => o.id == created!.id)
              .available,
          7,
        );
        await repository.setPublished(created, false);
        expect(
          (await meals.load()).meals.any((o) => o.id == created!.id),
          false,
        );
        await repository.setPublished(created, true);
        expect(
          (await meals.load()).meals.any((o) => o.id == created!.id),
          true,
        );
      } finally {
        if (created != null) await repository.setPublished(created, false);
        await api.logout();
        await customer.logout();
        api.client.close();
        customer.client.close();
      }
    },
    skip: !const bool.fromEnvironment('REBITE_LIVE_API'),
  );
}
