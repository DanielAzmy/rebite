import 'dart:typed_data';
import '../../../core/domain/account.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/domain_mapping.dart';
import '../domain/account_repository.dart';
import '../domain/provider_offer.dart';

class ApiAccountRepository implements AccountRepository {
  ApiAccountRepository(this._api);
  final ApiClient _api;
  @override
  Future<AccountOverview> load() => domainCall(() async {
    final user = await _api.request('GET', '/me');
    _api.user = user;
    final account = accountFromJson(user);
    if (!account.isActive || account.isCustomer) {
      return AccountOverview(account, [], []);
    }
    final responses = await Future.wait([
      _api.request('GET', account.isAdmin ? '/admin/accounts' : '/me/offers'),
      _api.request('GET', '/orders'),
    ]);
    final offers = <ProviderOffer>[];
    if (!account.isAdmin) {
      for (final json in responses[0]['items'] as List) {
        final draft = OfferDraft(
          title: json['title'] as String,
          description: json['description'] as String? ?? '',
          donation: json['type'] == 'donation',
          portions: json['total_portions'] as int,
          priceMinor: json['unit_price_minor'] as int,
          category: json['category_id'] as String,
          city: json['city_id'] as String,
          preparedAt: DateTime.parse(json['prepared_at'] as String).toLocal(),
          expiresAt: DateTime.fromMillisecondsSinceEpoch(
            json['expires_at'] as int,
          ),
          address: json['pickup_address'] as String,
          photoId: json['photo_file_id'] as String?,
          fulfillment: List<String>.from(json['fulfillment']),
        );
        final photo = draft.photoId == null
            ? null
            : await _api
                  .imageBytes(draft.photoId!)
                  .onError((_, _) => Uint8List(0));
        offers.add(
          ProviderOffer(
            json['id'] as String,
            json['status'] as String,
            json['available_portions'] as int,
            draft,
            photo: photo,
          ),
        );
      }
    }
    return AccountOverview(
      account,
      [
        for (final item in responses[0]['items'] as List)
          ManagedItem(
            item['id'] as String,
            (account.isAdmin ? item['full_name'] : item['title']) as String,
            item['status'] as String,
          ),
      ],
      [
        for (final order in responses[1]['items'] as List)
          orderFromJson(Map<String, dynamic>.from(order)),
      ],
      offers: offers,
    );
  });
  @override
  Future<void> approve(String accountId) => domainCall(() async {
    await _api.request(
      'POST',
      '/admin/accounts/$accountId/decisions',
      body: {'action': 'approve'},
    );
  });
  @override
  Future<void> transition(Order order, String action) => domainCall(() async {
    await _api.request(
      'POST',
      '/orders/${order.id}/transitions',
      body: {'action': action, 'expected_status': order.status},
    );
  });
  @override
  Future<void> logout() => domainCall(_api.logout);
  @override
  Future<OfferOptions> offerOptions() => domainCall(() async {
    final data = await Future.wait([
      _api.request('GET', '/offer-options', authenticated: false),
      _api.request('GET', '/registration/options', authenticated: false),
    ]);
    List<OfferChoice> choices(dynamic items) => [
      for (final item in items as List)
        OfferChoice(item['id'] as String, item['name'] as String),
    ];
    return OfferOptions(
      choices(data[0]['categories']),
      choices(data[1]['cities']),
    );
  });
  @override
  Future<String> uploadPhoto(OfferPhoto photo) => domainCall(() async {
    final data = await _api.upload(
      photo.bytes,
      photo.name,
      'meal_photo',
      mealPhoto: true,
    );
    return data['file_id'] as String;
  });
  @override
  Future<void> saveOffer(OfferDraft draft, {String? id, String? photoId}) =>
      domainCall(() async {
        await _api.request(
          id == null ? 'POST' : 'PATCH',
          id == null ? '/offers' : '/offers/$id',
          body: {
            'title': draft.title,
            'description': draft.description,
            'type': draft.donation ? 'donation' : 'discounted',
            'total_portions': draft.portions,
            'unit_price_minor': draft.donation ? 0 : draft.priceMinor,
            'currency': 'EGP',
            'category_id': draft.category,
            'city_id': draft.city,
            'prepared_at': draft.preparedAt.toUtc().toIso8601String(),
            'expires_at': draft.expiresAt.toUtc().toIso8601String(),
            'pickup_address': draft.address,
            'fulfillment': draft.fulfillment,
            if (photoId != null || draft.photoId != null)
              'photo_file_id': photoId ?? draft.photoId,
          },
        );
      });
  @override
  Future<void> setPublished(ProviderOffer offer, bool published) =>
      domainCall(() async {
        await _api.request(
          'POST',
          '/offers/${offer.id}/availability',
          body: {'published': published},
        );
      });
}
