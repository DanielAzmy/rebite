import '../../../core/domain/account.dart';
import '../../../core/presentation/action_model.dart';
import '../domain/account_repository.dart';
import '../domain/provider_offer.dart';

class AccountViewModel extends ActionModel {
  AccountViewModel(this._repository);
  final AccountRepository _repository;
  AccountOverview? overview;
  Future<AccountOverview> load() async => overview = await _repository.load();
  Future<bool?> approve(String id) => run(() async {
    await _repository.approve(id);
    return true;
  });
  Future<bool?> transition(Order order, String action) => run(() async {
    await _repository.transition(order, action);
    return true;
  });
  Future<bool?> setPublished(ProviderOffer offer, bool published) =>
      run(() async {
        await _repository.setPublished(offer, published);
        return true;
      });
  Future<void> logout() => _repository.logout();
}
