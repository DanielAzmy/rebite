import '../../../core/domain/account.dart';
import '../../../core/presentation/action_model.dart';
import '../domain/customer_repository.dart';
import '../domain/home_catalog.dart';

class HomeViewModel extends ActionModel {
  HomeViewModel(this._repository);
  final CustomerRepository _repository;
  Account? get account => _repository.account;
  Set<String> get favorites => _repository.favorites;
  List<Order> get orders => _repository.orders;
  List<String> get notifications => _repository.notifications;
  Future<HomeCatalog> load() => _repository.load();
  Future<void> favorite(HomeMeal meal, bool save) =>
      _repository.favorite(meal, save);
  Future<void> reserve(
    HomeMeal meal, {
    int quantity = 1,
    String fulfillment = 'pickup',
    String? address,
  }) => _repository.reserve(
    meal,
    quantity: quantity,
    fulfillment: fulfillment,
    address: address,
  );
  Future<void> cancel(Order order) => _repository.cancel(order);
  Future<void> logout() => _repository.logout();
  Future<bool?> perform(Future<void> Function() action) => run(() async {
    await action();
    return true;
  });
}
