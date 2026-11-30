import '../../../core/domain/account.dart';
import 'provider_offer.dart';

class ManagedItem {
  const ManagedItem(this.id, this.title, this.status);
  final String id, title, status;
}

class AccountOverview {
  const AccountOverview(
    this.account,
    this.items,
    this.orders, {
    this.offers = const [],
  });
  final List<ProviderOffer> offers;
  final Account account;
  final List<ManagedItem> items;
  final List<Order> orders;
}

abstract interface class AccountRepository {
  Future<AccountOverview> load();
  Future<void> approve(String accountId);
  Future<void> transition(Order order, String action);
  Future<void> logout();
  Future<OfferOptions> offerOptions();
  Future<String> uploadPhoto(OfferPhoto photo);
  Future<void> saveOffer(OfferDraft draft, {String? id, String? photoId});
  Future<void> setPublished(ProviderOffer offer, bool published);
}
