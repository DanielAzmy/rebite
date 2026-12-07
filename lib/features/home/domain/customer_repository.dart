import '../../../core/domain/account.dart';
import 'home_catalog.dart';

abstract interface class CustomerRepository implements HomeRepository {
  Account? get account;
  Set<String> get favorites;
  List<Order> get orders;
  List<String> get notifications;
  Future<void> favorite(HomeMeal meal, bool save);
  Future<void> reserve(
    HomeMeal meal, {
    int quantity = 1,
    String fulfillment = 'pickup',
    String? address,
  });
  Future<void> cancel(Order order);
  Future<void> logout();
}
